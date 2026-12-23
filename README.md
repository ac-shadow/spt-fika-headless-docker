# spt-fika-headless-docker

Runs the [Fika headless client](https://github.com/project-fika/Fika-Headless) for SPT 5 on x86-64 Linux, using Wine.

Requirements and general setup are covered in the [Fika wiki](https://wiki.project-fika.com/advanced-features/headless-client).

## Running

1. Create a headless profile: set `headless.profiles.amount` to `1` in the server's `fika.jsonc` and restart the server. Its
   id is in the server log.
2. Copy [`compose.yaml`](deploy/compose.yaml) and [`.env.example`](deploy/.env.example) into a directory on the Docker host.
3. Rename `.env.example` to `.env` and adjust it.
4. Copy a working SPT client into `game` next to `compose.yaml`. It must have been started through the SPT launcher at least
   once, and the user in `PUID`/`PGID` needs write access to the folder.
5. Install the [Fika client](https://github.com/project-fika/Fika-Plugin/releases) and
   [Fika Headless](https://github.com/project-fika/Fika-Headless/releases) in the copy, in versions that match the server.
6. Start the client:

   ```bash
   docker compose up -d
   docker compose logs -f
   ```

The client is ready when the log shows `Connected to HeadlessWebSocket`, which can take a few minutes. Players who are in the
game also get a notification when it connects. To use it, check `Use Headless Host` when hosting a raid. The container restarts
after each raid.

## Environment variables

| Variable        | Default  | Description                                                                         |
| --------------- | -------- | ----------------------------------------------------------------------------------- |
| `SERVER_URL`    | required | Address of the SPT server, e.g. `https://192.168.1.10:6969`                         |
| `PROFILE_ID`    | required | Id of the headless profile on the server                                            |
| `FORCE_IP`      |          | Address players connect to for the raid. If empty, `com.fika.core.cfg` is unchanged |
| `PUID` / `PGID` | 1000     | User the client runs as                                                             |

## Network

Players connect to `FORCE_IP` on UDP port `25565`, so that port has to be reachable for all of them. The published port has to
be the same as `UDP Port` in `BepInEx/config/com.fika.core.cfg`.

## Limitations

- Bundles from server mods are not downloaded, and the client doesn't start if any are missing. Start a normal client through
  the SPT launcher and copy its `SPT_Runtime/user/cache/bundles` to the same place in the game folder.
- Errors about missing shaders and `PlayerPrefs` in the log are harmless.

## Releasing

Push a version tag from `main`. The `Release` workflow then pushes `:1.0.0`, `:1.0`, `:1` and `:latest`, and creates a GitHub
release with generated notes. A tag such as `v1.1.0-rc.1` becomes a pre-release and only pushes `:1.1.0-rc.1`.

```bash
git tag v1.0.0
git push origin v1.0.0
```

## Local development

```bash
docker build -t fika-headless:dev .
```

Linting, as in CI:

```bash
docker run --rm -v "$PWD:/repo" -w /repo rhysd/actionlint
docker run --rm -v "$PWD:/repo" -w /repo koalaman/shellcheck entrypoint.sh
docker run --rm -v "$PWD:/repo" -w /repo mvdan/shfmt -d .
docker run --rm -i hadolint/hadolint < Dockerfile
```

On Windows Git Bash, prefix the `docker run` commands with `MSYS_NO_PATHCONV=1`.
