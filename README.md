# Nix Flake/Package for Ocicl

Ocicl is a tool for Common Lisp development and modern alternative to Quicklisp.
https://github.com/ocicl/ocicl

It provides:
- Package management: A modern alternative to quicklisp for ASDF system
  distribution and management
- Code linting: An integrated linter that checks your code for style issues,
  common errors, and best practices
- Project scaffolding: Template-based project creation to quickly start new
  applications

# ocicl-nix

A standalone Ocicl package built using the SBCL provided by Nixpkgs.
The flake exports packages for:

- `aarch64-darwin` (macOS / Apple Silicon)
- `x86_64-darwin` (macOS / Intel)
- `aarch64-linux` (Linux / ARM64)
- `x86_64-linux` (Linux / x86-64)

Nix selects the package for the current system. The overlay uses the
package set into which it is imported and needs no platform-specific
configuration.

The executable, bundled ASDF, Lisp runtime, and templates remain in the
Nix store. There is no nix-darwin/NixOS module, additional SBCL launcher,
or `ocicl setup` step.

Ocicl-managed Common Lisp systems are installed to writable project/user
directories.

## Versioning

The initial upstream source is the official release `v2.21.0`. The
package version is read from upstream `ocicl.asd`; there is no second
version number to maintain in `package.nix`.

To select GitHub's newest stable release and update `flake.lock`:

```sh
./update-release
```

The updater uses Bash, `curl`, and Nix. It modifies `flake.nix` and `flake.lock`. A plain `nix flake update` will not advance a fixed release tag.

## Test without installing

Run on a supported host:

```sh
nix flake show
nix shell .#default --command ocicl version
```

Nix may fetch/build packages, write into the store/cache, and create
`flake.lock`. The executable build has not been tested on every target system.

## Installation

Include this flake as an input to your NixOS or nix-darwin flake, and
include its `overlays.default` in `nixpkgs.overlays`. Then add
`pkgs.ocicl` to `environment.systemPackages`.

For example, in the system flake's `inputs`:

```nix
ocicl-nix.url = "path:/path/to/ocicl-nix";
ocicl-nix.inputs.nixpkgs.follows = "nixpkgs";
```

The package can also be used directly through `nix shell`, or installed
in a user profile by Nix without importing the overlay.

## SBCL integration

The package does not change the normal SBCL startup. The user chooses
whether to load the runtime in `~/.sbclrc`. If Ocicl is installed in the
NixOS or nix-darwin system profile:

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

For other installation methods, change only the pathname passed to
`truename` to the actual installed `ocicl` executable, such as the
executable in a Nix user profile. The relative runtime location within
the package does not change between macOS and Linux.

The Nix build precompiles the included ASDF for the SBCL version used
for building Ocicl. Other SBCL versions can load the bundled ASDF
source without writing FASLs to the Nix store. The Ocicl executable's
reported version is also embedded in the installed runtime at build
time, without running `ocicl setup`.
