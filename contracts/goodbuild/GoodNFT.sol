// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// GoodBuild template: an ERC-721 collection. Anyone mints the next one, free or for a price in an ERC-20 such as G$, up to a max supply and an optional limit per wallet. The owner sets the metadata link and takes the takings out.
/// Built from audited OpenZeppelin parts and tested by GoodBuild. Inherit it; don't copy or edit it.

import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {Ownable2Step} from "@openzeppelin/contracts/access/Ownable2Step.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

import {Context} from "@openzeppelin/contracts/utils/Context.sol";
import {GoodBuildContext} from "./GoodBuildContext.sol";

abstract contract GoodNFT is ERC721, Ownable2Step, ReentrancyGuard, GoodBuildContext {
    // Who is calling: the person, also when their tap came through GoodBuildTap (GoodBuildContext, D255).
    function _msgSender() internal view virtual override(Context, GoodBuildContext) returns (address) {
        return GoodBuildContext._msgSender();
    }

    function _msgData() internal view virtual override(Context, GoodBuildContext) returns (bytes calldata) {
        return GoodBuildContext._msgData();
    }

    function _contextSuffixLength() internal view virtual override(Context, GoodBuildContext) returns (uint256) {
        return GoodBuildContext._contextSuffixLength();
    }

    using SafeERC20 for IERC20;

    /// The token the price is paid in; address(0) when minting is free.
    IERC20 public immutable payToken;
    uint256 public immutable price;
    uint256 public immutable maxSupply;
    /// 0 means no limit.
    uint256 public immutable maxPerWallet;
    uint256 public totalMinted;
    mapping(address => uint256) public mintedBy;
    string private baseTokenURI;

    error SoldOut();
    error WalletLimitReached();
    error PriceNeedsToken();
    error ZeroSupply();
    error NothingToWithdraw();
    error ZeroAddress();

    event Minted(address indexed to, uint256 indexed tokenId);
    event BaseURISet(string uri);
    event Withdrawn(address indexed to, uint256 amount);

    constructor(
        string memory name_,
        string memory symbol_,
        IERC20 payToken_,
        uint256 price_,
        uint256 maxSupply_,
        uint256 maxPerWallet_,
        string memory baseURI_,
        address owner_
    ) ERC721(name_, symbol_) Ownable(owner_) {
        if (price_ != 0 && address(payToken_) == address(0)) revert PriceNeedsToken();
        if (maxSupply_ == 0) revert ZeroSupply();
        payToken = payToken_;
        price = price_;
        maxSupply = maxSupply_;
        maxPerWallet = maxPerWallet_;
        baseTokenURI = baseURI_;
    }

    /// Mints the next token to the caller, paying the price first (approve payToken for price before).
    function mint() external nonReentrant returns (uint256 tokenId) {
        if (totalMinted >= maxSupply) revert SoldOut();
        if (maxPerWallet != 0 && mintedBy[_msgSender()] >= maxPerWallet) revert WalletLimitReached();
        tokenId = ++totalMinted;
        mintedBy[_msgSender()] += 1;
        if (price != 0) payToken.safeTransferFrom(_msgSender(), address(this), price);
        _mint(_msgSender(), tokenId);
        emit Minted(_msgSender(), tokenId);
    }

    function setBaseURI(string calldata uri) external onlyOwner {
        baseTokenURI = uri;
        emit BaseURISet(uri);
    }

    function withdraw(address to) external onlyOwner nonReentrant {
        if (to == address(0)) revert ZeroAddress();
        if (address(payToken) == address(0)) revert NothingToWithdraw();
        uint256 amount = payToken.balanceOf(address(this));
        if (amount == 0) revert NothingToWithdraw();
        payToken.safeTransfer(to, amount);
        emit Withdrawn(to, amount);
    }

    function remaining() external view returns (uint256) {
        return maxSupply - totalMinted;
    }

    function _baseURI() internal view virtual override returns (string memory) {
        return baseTokenURI;
    }
}
