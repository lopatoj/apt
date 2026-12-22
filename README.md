# apt.lopa.to

Personal apt repository for ROS 2 packages (Jazzy on noble, Lyrical on resolute; amd64 + arm64).

## Use it

```bash
sudo curl -fsSL https://apt.lopa.to/repo.asc -o /usr/share/keyrings/lopato-apt.asc
echo "deb [signed-by=/usr/share/keyrings/lopato-apt.asc] https://apt.lopa.to $(lsb_release -cs) main" \
  | sudo tee /etc/apt/sources.list.d/lopato-apt.list
sudo apt update

# optional: let rosdep resolve these packages
echo "yaml https://apt.lopa.to/rosdep/local.yaml" \
  | sudo tee /etc/ros/rosdep/sources.list.d/50-lopato.list
rosdep update
```

## How it works

Nothing built is committed here. `packages.yaml` lists source repos and release tags;
`.github/workflows/publish.yml` downloads the `.deb` assets of those releases, builds a
signed repo with reprepro (`scripts/build-repo.sh`), deploys it to GitHub Pages, then
installs every package in clean `ros:jazzy` / `ros:lyrical` containers as a smoke test.

## Add a package

1. Add its rosdep key(s) to `rosdep/local.yaml` and push (so other packages can depend on it).
2. In the package repo, copy `templates/release-debs.yml` to `.github/workflows/` and add
   the `APT_DISPATCH_TOKEN` secret.
3. Keep every `package.xml` in the repo at the same version (lockstep), then release with
   `catkin_generate_changelog` → edit changelogs → commit → `catkin_prepare_release --bump patch`
   (or `minor` / `major`). That bumps all packages, commits, and pushes an `x.y.z` tag.
   The release workflow fails if any `package.xml` version differs from the tag.

The release workflow builds the `.debs`, attaches them to the GitHub release and dispatches
to this repo, which adds/updates the entry in `packages.yaml` and republishes.

To remove a package or roll back, edit `packages.yaml` and push.

**Never republish a version.** For packaging-only fixes bump the Debian increment
(`bloom-generate rosdebian -i 1` → `x.y.z-1noble`) or the package version.

## One-time setup

- Settings → Pages → Source: **GitHub Actions** (the custom domain stays as is).
- Secret `APT_SIGNING_KEY`: ASCII-armored, passphrase-less secret key that can sign for
  `EA40B7E574640BB5` (ideally a signing subkey only).
- Optional secret `RELEASE_READ_TOKEN`: only needed if a source repo is private.
