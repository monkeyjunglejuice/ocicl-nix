{
  lib,
  stdenvNoCC,
  sbcl,
  makeWrapper,
  zstd,
  git,
  src,
  version,
}:

stdenvNoCC.mkDerivation {
  pname = "ocicl";
  inherit src version;

  nativeBuildInputs = [ sbcl makeWrapper ];

  dontConfigure = true;
  dontStrip = true;

  buildPhase = ''
    runHook preBuild

    export HOME="$TMPDIR"

    sbcl --dynamic-space-size 3072 --no-userinit \
      --eval '(load "runtime/asdf.lisp")' \
      --eval '(progn
        (asdf:initialize-source-registry
          (list :source-registry
            :inherit-configuration
            (list :also-exclude "egcl-systems")
            (list :tree (uiop:getcwd))))
        (asdf:make :ocicl)
        (sb-ext:quit))'

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p "$out/bin" "$out/share/ocicl"
    install -m 755 ocicl "$out/bin/ocicl"
    cp -R runtime/. "$out/share/ocicl/"
    cp -R templates "$out/share/ocicl/templates"
    chmod u+w "$out/share/ocicl/ocicl-runtime.lisp"

    # Keep ASDF 3.3.7. Never compile FASLs into the read-only store
    # at runtime; load the source if the matching FASL is absent.
    substituteInPlace "$out/share/ocicl/ocicl-runtime.lisp" \
      --replace-fail \
        '(load (compile-file asdf-file :verbose nil :output-file asdf-fasl) :verbose nil)' \
        '(load asdf-file :verbose nil)'

    # The setup command normally embeds the executable's version in
    # the runtime. Perform the same substitution directly in $out.
    runtimeVersion=$("$out/bin/ocicl" version | \
      sed -n 's/^ocicl version:[[:space:]]*//p')
    test -n "$runtimeVersion"
    substituteInPlace "$out/share/ocicl/ocicl-runtime.lisp" \
      --replace-fail \
        '(defconstant +version+ "UNKNOWN")' \
        "(defconstant +version+ \"$runtimeVersion\")"

    # Precompile the bundled ASDF for the same SBCL that builds Ocicl.
    # Other SBCL versions can load its source instead.
    sbcl --no-userinit --non-interactive \
      --eval "
        (let* ((source #P\"$out/share/ocicl/asdf.lisp\")
               (fasl (make-pathname
                       :defaults (compile-file-pathname source)
                       :name (format nil \"asdf-~A-~A-~A\"
                                     (lisp-implementation-type)
                                     (lisp-implementation-version)
                                     (machine-type)))))
          (compile-file source :output-file fasl))"

    wrapProgram "$out/bin/ocicl" \
      --prefix PATH : "${lib.makeBinPath [ git zstd ]}" \
      --prefix OCICL_TEMPLATE_PATH : "$out/share/ocicl/templates"

    runHook postInstall
  '';

  meta = {
    description = "OCI-based ASDF system manager for Common Lisp";
    homepage = "https://github.com/ocicl/ocicl";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux ++ lib.platforms.darwin;
    mainProgram = "ocicl";
  };
}
