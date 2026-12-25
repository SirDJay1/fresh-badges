// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

import {GoodNFT} from "./goodbuild/GoodNFT.sol";

error CredentialIsNonTransferable();

abstract contract CampusCredential is GoodNFT {
    mapping(address => uint256) public credentialOf;

    // owner_ is the person's own wallet, never msg.sender: the daily contract deploys this with CREATE2.
    constructor(string memory name_, string memory symbol_, IERC20 token_, uint256 price_, uint256 cap_, address owner_)
        GoodNFT(name_, symbol_, token_, price_, cap_, 1, "", owner_) {}

    function _update(address to, uint256 id, address auth) internal virtual override returns (address) {
        if (!(_ownerOf(id) == address(0) && to != address(0))) revert CredentialIsNonTransferable();
        address from = super._update(to, id, auth);
        credentialOf[to] = id;
        return from;
    }
}

error InvalidReporterWallet();
error ReporterNotOnRoster();

contract FreshBadges24dd is CampusCredential {
    struct Entry {
        uint256 id;
        string title;
        address person;
        uint256 amount;
        uint8 state;
    }

    mapping(address => bool) public approved;
    event RosterApproved(address indexed reporter);

    constructor(address owner_) CampusCredential("Fresh Badges", "PRESS", IERC20(address(0)), 0, 100, owner_) {
        approved[owner_] = true;
    }

    function approveReporter(address reporter) external onlyOwner {
        if (reporter == address(0)) revert InvalidReporterWallet();
        approved[reporter] = true;
        emit RosterApproved(reporter);
    }

    function _update(address to, uint256 id, address auth) internal override returns (address) {
        if (!approved[to]) revert ReporterNotOnRoster();
        return super._update(to, id, auth);
    }

    function tokenURI(uint256 id) public view override returns (string memory) {
        ownerOf(id);
        return "data:application/json,%7B%22name%22%3A%22Campus%20Press%20Club%20Badge%22%2C%22description%22%3A%22Issued%20to%20a%20wallet%20on%20the%20campus%20editor%20roster.%22%7D";
    }

    function dashboard(address user) external view returns (uint256[4] memory m, Entry[] memory rows) {
        uint256 id = credentialOf[user];
        uint256 flags = approved[user] && id == 0 && totalMinted < maxSupply ? 1 : 0;
        if (user == owner()) flags |= 2;
        m = [totalMinted, maxSupply - totalMinted, id, flags];
        rows = new Entry[](id == 0 ? 0 : 1);
        if (id != 0) rows[0] = Entry(id, "Campus Press Club member", user, 0, 0);
    }
}
