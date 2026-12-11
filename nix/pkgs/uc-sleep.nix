{
  fetchFromGitHub,
  lib,
  python3Packages,
}:
python3Packages.buildPythonApplication (finalAttrs: {
  pname = "uc-sleep";
  version = "0-unstable-2025-12-15";
  format = "other";

  src = fetchFromGitHub {
    owner = "robertjakub";
    repo = "uConsole-sleep";
    rev = "fb97421766eea93f55ac31d1865c47e0913cee70";
    hash = "sha256-zJzKKENLPsgun7zGSpNLy6LPcdO55F/XeLDbAxxZpD0=";
  };

  dependencies = [
    python3Packages.python-uinput
    python3Packages.inotify-simple
  ];

  nativeBuildInputs = [
    python3Packages.pyinstaller
  ];

  buildPhase = ''
    runHook preBuild
    cd src
    pyinstaller --clean --noconfirm --hidden-import=_libsuinput -F --distpath . sleep_power_control.py
    pyinstaller --clean --noconfirm --hidden-import=_libsuinput -F --distpath . sleep_remap_powerkey.py
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p $out/bin
    install -m 0555 sleep_power_control $out/bin
    install -m 0555 sleep_remap_powerkey $out/bin
    runHook postInstall
  '';

  meta = {
    description = "Sleep and power-key control for the uConsole";
    mainProgram = "sleep_power_control";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
  };
})
