# Server Killer

Server Killer is a simple native macOS app for developers who forget which local dev servers are still running.

It scans for likely development servers, shows them in one clean window, and lets you kill a single server or all visible servers with confirmation.

## Features

- Native SwiftUI macOS app
- Menu bar status item
- Manual refresh, so it stays lightweight
- Shows likely dev servers only
- Kill one server from the app or menu bar
- Kill all visible servers with confirmation
- Confirmation shows the process and port before killing
- No login item, no background polling, no privileged helper

## Requirements

- macOS 14 or newer
- Xcode command line tools
- Swift 5.9 or newer

## Run Locally

```sh
./script/build_and_run.sh
```

To build and verify the app bundle:

```sh
./script/build_and_run.sh --verify
```

The script builds the SwiftPM app, stages `Server Killer.app` in `dist/`, and launches it.

## How It Works

Server Killer uses:

```sh
/usr/sbin/lsof -nP -iTCP -sTCP:LISTEN
```

It filters for user-owned, likely development servers on common dev ports and ignores system/root-owned listeners, privileged ports below `1024`, and the app's own process.

When you kill a server, Server Killer sends `SIGTERM` to that process.

## Safety

Server Killer is intentionally conservative:

- It only shows likely dev servers.
- It asks before killing one server.
- It asks before killing all servers.
- It does not use `SIGKILL`.
- It does not install a privileged helper.

## License

MIT License. See [LICENSE](LICENSE).
