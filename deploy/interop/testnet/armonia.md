# Armonia key login on FullOn testnet

This route is for testnet acceptance. Production chain configuration is unchanged.

Required source surfaces:

- `interopproxy`: native K1 `bindarm` / `pusharm` actions and a fresh `syncroutes`.
- Relayer: `armonia` / `antelope_k1_message`, `l2_pubkey` on bind, and preferred-name allocation.
- Miner: existing restricted `relay` permission linked to these two actions, without changing keys or using `active` for routine relaying.
- TrueDEX: `REACT_APP_ARMONIA_INTEROP=true` on testnet; production remains false.

The external identity is `amax:` plus compressed K1 key hex, accepting legacy
AMAX/FU and PUB_K1 encodings. It proves possession of a wallet key, not ownership
of an account name on the external chain. Source authority/key rotation does not
automatically migrate an existing proxy binding or any proxy assets.

`prepare` accepts `preferred_account` for an Armonia binding. A freely creatable,
available 12-character name is preferred. Taken, short, premium or suffix names
fall back to a generated `i...` candidate. The final FullOn name is included in the
signed domain. Submission rechecks availability and returns a conflict if the
candidate changed; prepare and sign anew, never silently rename an old signature.

Deploy only a controlled image from the pinned runtime base, without pulling at
startup. Back up the existing WASM/ABI, compose and routes first. Check the chain
ID, ABI compatibility, deployed code hash, miner links and irreversibility. Verify
all previously enabled routes still work after adding the new route. Do not
activate a production route before completing wallet acceptance.

Acceptance must distinguish HTTP 202 (accepted, still pending) from rejection.
Record the original transaction ID and reconcile it without rebroadcasting.
Check executed receipts at or below LIB, including a binding in the current LIB
on an idle elastic chain. Test same-name creation, collision fallback, a signed
candidate race, duplicate bind rejection, expiry, native execution and nonce
replay. Real APLink phone signing remains a separate acceptance step.
