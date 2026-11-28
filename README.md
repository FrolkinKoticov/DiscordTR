# DiscordTR

A macOS menu bar app for using Discord where it is blocked by DPI (for example in Turkey), without a VPN.

It runs [SpoofDPI](https://github.com/xvzc/SpoofDPI) as a local proxy, points the system HTTPS proxy at it (Discord's updater only follows the system proxy), and restarts Discord through it. On Stop or Quit, your previous proxy settings are restored.

## Requirements

- macOS 13 or later, Apple Silicon (Homebrew at `/opt/homebrew`)
- Xcode Command Line Tools (`xcode-select --install`)
- `brew install spoofdpi`

## Install

```sh
git clone https://github.com/FrolkinKoticov/DiscordTR.git
cd DiscordTR
./build.sh
```

This builds `~/Applications/DiscordTR.app`. Open it and a speech-bubble icon appears in the menu bar.

## Use

1. Turn your VPN off.
2. Click the menu bar icon and choose **Start + open Discord**.
3. Choose **Stop** when you are done. While the bypass is on, all HTTPS traffic on the Mac goes through SpoofDPI.

Always open Discord through DiscordTR: a Discord started from the Dock skips the bypass.

## Troubleshooting

**`zsh: command not found: brew`** — Homebrew is installed but not on your PATH. Run:

```sh
echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> ~/.zprofile
source ~/.zprofile
```

No Homebrew at all? Install it from [brew.sh](https://brew.sh) first.

## Limitations

- Voice and video use UDP, which the proxy does not carry. If voice servers are blocked too, calls may still need a VPN.
- If the blocking method changes, adjust the SpoofDPI arguments in `Sources/DiscordTR/DiscordTRApp.swift` (see `spoofdpi --help`).

## License

MIT
