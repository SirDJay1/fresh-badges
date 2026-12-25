import { FreshBadges24ddAbi, FreshBadges24ddAddress } from "../contracts";
import { chain } from "../lib/chain";
import { toHex } from "viem";
import type { Action, Field, Snapshot } from "./types";
import { amount, integer, text, walletAddress } from "./types";

export const address = FreshBadges24ddAddress[chain.id];
export const abi = FreshBadges24ddAbi;
export const display = {
  "note": "The editor checks the roster before approving a wallet. A badge stays with the wallet that claimed it. The mint has a Celo network fee.",
  "empty": "No badge is visible for this wallet yet.",
  "ledger": "Your press badge",
  "actionTitle": "Newsroom desk",
  "metricLabels": [
    "Badges issued",
    "Badges left"
  ],
  "states": [
    "Issued"
  ],
  "mark": "✦"
};
export function actions(data: Snapshot, account: string): Action[] {
  const result: Action[] = [];
  if (data.metrics[3] & 1n) result.push({ button: "Mint press badge", done: "Press badge minted", method: "mint" });
  if (data.metrics[3] & 2n) result.push({ button: "Approve reporter", done: "Reporter approved", method: "approveReporter",
    fields: [{ key: "person", label: "Recipient wallet", kind: "address", example: "0x…" }], args: (v) => [walletAddress(v.person)] });
  return result;
}
