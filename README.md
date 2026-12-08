# ocicl-nix

A standalone Nix package for [Ocicl](https://github.com/ocicl/ocicl), built using the SBCL provided by Nixpkgs.

## About Ocicl

Ocicl is a tool for Common Lisp development and a modern alternative to Quicklisp.

It provides:

- **Package management:** A modern alternative to Quicklisp for ASDF system distribution and management
- **Code linting:** An integrated linter that checks your code for style issues, common errors, and best practices
- **Project scaffolding:** Template-based project creation to quickly start new applications

## Supported platforms

The flake exports packages for:

- `aarch64-darwin` (macOS / Apple Silicon) ✅ tested
- `x86_64-darwin` (macOS / Intel)❓not tested
- `aarch64-linux` (Linux / ARM64)❓not tested
- `x86_64-linux` (Linux / x86-64)❓not tested

Nix selects the package for the current system. The overlay uses the package set into which it is imported and needs no platform-specific configuration.

The executable, bundled ASDF, Lisp runtime, and templates are installed entirely in the Nix store. **Running `ocicl setup` is not required.**

Ocicl-managed Common Lisp systems are installed to writable project/user directories.

## Versioning

The flake tracks official stable Ocicl releases. The package version is read from upstream `ocicl.asd`; there is no second version number to maintain in `package.nix`.

A GitHub Actions workflow checks for new stable releases daily at 11:11 AM Singapore/Malaysia time (UTC+8). When a new release is available, it automatically updates `flake.nix` and `flake.lock` and commits the changes to the repository.

Users referencing this repository as a flake input receive the latest packaged Ocicl release through their usual `nix flake update`.

To synchronize a local checkout with the automatically updated repository:

```sh
git pull --ff-only
```

To select GitHub's newest stable release manually and update `flake.lock`:

```sh
./update-release
```

The updater uses Bash, `curl`, and Nix. It modifies `flake.nix` and `flake.lock` without requiring GitHub authentication.

## Test without installing

Run on a supported host:

```sh
nix flake show
nix shell .#default --command ocicl version
```

Nix may fetch/build packages and write into the store/cache. The executable build has not been tested on every target system.

## Installation

Include this flake as an input to your NixOS or nix-darwin flake, and include its `overlays.default` in `nixpkgs.overlays`. Then add `pkgs.ocicl` to `environment.systemPackages`.

For example, in the system flake's `inputs`:

```nix
ocicl-nix.url = "path:/path/to/ocicl-nix";
ocicl-nix.inputs.nixpkgs.follows = "nixpkgs";
```

The package can also be used directly through `nix shell`, or installed in a user profile by Nix without importing the overlay.

## SBCL integration

The package does not change the normal SBCL startup. The user chooses whether to load the runtime in `~/.sbclrc`. If Ocicl is installed in the NixOS or nix-darwin system profile:

```lisp
#-ocicl
(load (merge-pathnames
       #P"../share/ocicl/ocicl-runtime.lisp"
       (truename #P"/run/current-system/sw/bin/ocicl")))

(asdf:initialize-source-registry
  (list :source-registry
        (list :directory (uiop:getcwd))
        :inherit-configuration))
```

For other installation methods, change only the pathname passed to `truename` to the actual installed `ocicl` executable, such as the executable in a Nix user profile. The relative runtime location within the package does not change between macOS and Linux.

The Nix build precompiles the included ASDF for the SBCL version used for building Ocicl. Other SBCL versions can load the bundled ASDF source without writing FASLs to the Nix store. The Ocicl executable's reported version is also embedded in the installed runtime at build time, without running `ocicl setup`.
