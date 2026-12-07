{
  fetchPypi,
  lib,
  python3Packages,
}:
let
  inherit (python3Packages)
    buildPythonApplication
    buildPythonPackage
    charset-normalizer
    cryptography
    idna
    jmespath
    packaging
    pyjwt
    urllib3
    ;
  wheel = pname: version: sha256: {
    inherit pname version;
    format = "wheel";
    src = fetchPypi {
      pname = builtins.replaceStrings [ "-" ] [ "_" ] pname;
      inherit version sha256;
      format = "wheel";
      dist = "py3";
      python = "py3";
    };
  };
  certifi = buildPythonPackage (
    wheel "certifi" "2026.11.20" "7422df25243767b9877031a2248cb14d09ddac9beee846f4cef3d5c9191d488f"
  );
  click = buildPythonPackage (
    wheel "click" "8.4.2" "e6f9f66136c816745b9d65817da91d61d957fb16e02e4dcd0552553c5a197b76"
  );
  requests = buildPythonPackage (
    wheel "requests" "2.34.2" "2a0d60c172f83ac6ab31e4554906c0f3b3588d37b5cb939b1c061f4907e278e0"
    // {
      dependencies = [
        certifi
        charset-normalizer
        idna
        urllib3
      ];
    }
  );
  globusSdk = buildPythonPackage (
    wheel "globus-sdk" "4.9.0" "7bbc33745b2daa0bfc080bd588be1643288ebb76949c410daae79ed29b2920b0"
    // {
      dependencies = [
        cryptography
        pyjwt
        requests
      ];
    }
  );
in
buildPythonApplication (
  wheel "globus-cli" "3.45.0" "c9738d3df9ac80c881f835b733a971f149480132493ec03b1cfe6f71c2c35271"
  // {
    dependencies = [
      certifi
      click
      globusSdk
      jmespath
      packaging
      requests
    ];
    pythonImportsCheck = [ "globus_cli" ];
    meta = {
      description = "Globus command-line interface with the logout token revocation fix";
      homepage = "https://github.com/globus/globus-cli";
      license = lib.licenses.asl20;
      mainProgram = "globus";
    };
  }
)
