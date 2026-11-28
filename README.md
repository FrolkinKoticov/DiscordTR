# DiscordTR

A macOS menu bar app for using Discord where it is blocked by DPI (for example in Turkey), without a VPN.

It runs [SpoofDPI](https://github.com/xvzc/SpoofDPI) as a local proxy, points the system HTTPS proxy at it (Discord's updater only follows the system proxy), and restarts Discord through it. On Stop or Quit, your previous proxy settings are restored.

## Requirements

- macOS 13 or later (Apple Silicon or Intel)
- [Homebrew](https://brew.sh)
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

**`zsh: command not found: brew`** — first check whether Homebrew is installed:

```sh
ls /opt/homebrew/bin/brew /usr/local/bin/brew
```

- Neither file exists: install Homebrew from [brew.sh](https://brew.sh). At the end, the installer prints the PATH commands to run; run them.
- One exists but `brew` is still not found: add it to your PATH, using the path that exists:

  ```sh
  echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> ~/.zprofile   # Apple Silicon
  echo 'eval "$(/usr/local/bin/brew shellenv)"' >> ~/.zprofile      # Intel
  source ~/.zprofile
  ```

**`.zprofile: no such file or directory: /opt/homebrew/bin/brew`** — a PATH line was added for a Homebrew that isn't there. Open the file with `open -e ~/.zprofile`, delete the `brew shellenv` lines, save, then follow the steps above.

## Limitations

- Voice and video use UDP, which the proxy does not carry. If voice servers are blocked too, calls may still need a VPN.
- If the blocking method changes, adjust the SpoofDPI arguments in `Sources/DiscordTR/DiscordTRApp.swift` (see `spoofdpi --help`).

## License

MIT
