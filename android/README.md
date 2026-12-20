# Signing key

`sideload.keystore` (alias `sideload`, password `sideload`) signs the APKs that the release
workflow builds, so each new version installs over the previous one on the Thor.

It is a throwaway key for personal sideloading and is public in this repository. Before
publishing the game anywhere (Play Store, itch.io …), make a private key and add it as
repository secrets `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_ALIAS` and
`ANDROID_KEYSTORE_PASSWORD`; the workflow uses those automatically when they exist.
(Switching keys means uninstalling the old build once.)
