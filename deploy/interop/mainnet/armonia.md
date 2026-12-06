# Armonia proxy login on FullOn mainnet

Armonia native K1 binding and execution require interopproxy v4.1.0 and the
relayer implementation from flon-core afb9cc2fa. Keep the signing protocol
`fullon-interop-v1`; do not change the miner key or funding policy.

Before activation, back up WASM, ABI, route map, compose and relayer routes.
Apply code, ABI, `syncroutes`, and the existing miner's restricted `relay`
links for `bindarm` and `pusharm` atomically. Verify the release WASM SHA256
`2e11641663fe4f8e2aa990704411c396e4cb12b7a421f1afe75df7792b35fb4a`
and the executed transaction at or below LIB before enabling the frontend.

Use a locally built image from the pinned v0.9.4 history base and the tested
Armonia relayer binary. Preserve existing node plugins and settings. Do not
pull an image at startup. Add the mainnet route manifest and verify all existing
routes retain their readiness. Keep TCP submission disabled and retain the
existing private Unix-socket gateway.

TrueDEX may enable `REACT_APP_ARMONIA_INTEROP=true` on `fullon-mainnet` after
these checks. This does not enable production market making. The Armonia wallet
signs a destination-specific native K1 domain; keys remain in the wallet.
Prefer the source account name when freely creatable; on conflict choose a
generated name and include that final name in the signature. No signature can
silently authorize a replacement candidate. Source account names themselves
are not authenticated by the key binding, and key rotation is not automatic.

The controlled public-testnet acceptance covers binding, collision fallback,
expiry, replay and execution. Physical APLink phone authorization is a separate
user acceptance check. Never report a prepared mainnet request as a completed
mainnet wallet transaction. Do not create funded mainnet test accounts as a
readiness check.
