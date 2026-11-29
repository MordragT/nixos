self: pkgs:
let
  inherit (self) callPackage;
in
{
  acestep-cpp-vulkan = callPackage ./acestep-cpp-vulkan { };
  byfl = callPackage ./byfl { };
  chatgpt = callPackage ./chatgpt { };
  command-code = callPackage ./command-code { };

  cosmic-ext-accounts = callPackage ./cosmic-ext-accounts { };
  cosmic-ext-applet-clipboard-manager = callPackage ./cosmic-ext-applet-clipboard-manager { };
  cosmic-ext-applet-kdeconnect = callPackage ./cosmic-ext-applet-kdeconnect { };
  cosmic-ext-applet-emoji-selector = callPackage ./cosmic-ext-applet-emoji-selector { };
  cosmic-ext-applet-gamemode-status = callPackage ./cosmic-ext-applet-gamemode-status { };
  cosmic-ext-applet-git-work = callPackage ./cosmic-ext-applet-git-work { };
  cosmic-ext-applet-logomenu = callPackage ./cosmic-ext-applet-logomenu { };
  cosmic-ext-applet-music-player = callPackage ./cosmic-ext-applet-music-player { };
  cosmic-ext-applet-system-monitor = callPackage ./cosmic-ext-applet-system-monitor { };
  cosmic-ext-applet-tailscale = callPackage ./cosmic-ext-applet-tailscale { };
  cosmic-ext-bg-theme = callPackage ./cosmic-ext-bg-theme { };
  cosmic-ext-calendar = callPackage ./cosmic-ext-calendar { };

  dud = callPackage ./dud { };
  ensembles = callPackage ./ensembles { };
  epic-asset-manager = callPackage ./epic-asset-manager { };
  fan-control = callPackage ./fan-control { };
  gather = callPackage ./gather { };
  ggml-openvino = callPackage ./ggml-openvino { };
  ggml-sycl = callPackage ./ggml-sycl { };

  intel-ccl = callPackage ./intel-ccl { };
  intel-dnnl = callPackage ./intel-dnnl { };
  intel-metrics = callPackage ./intel-metrics { };
  intel-mkl = callPackage ./intel-mkl { };
  intel-mpi = callPackage ./intel-mpi { };
  intel-oneapi = callPackage ./intel-oneapi { };
  intel-pti = callPackage ./intel-pti { };
  intel-tbb = callPackage ./intel-tbb { };
  intel-tcm = callPackage ./intel-tcm { };

  kokoros = callPackage ./kokoros { };
  lemonade-server = callPackage ./lemonade-server { };
  llama-cpp-openvino = callPackage ./llama-cpp-system-ggml {
    ggml = self.ggml-openvino;
  };
  llama-cpp-sycl = callPackage ./llama-cpp-system-ggml {
    ggml = self.ggml-sycl;
  };
  lottieconv = callPackage ./lottieconv { };
  neural-pixel = callPackage ./neural-pixel { };
  ollama-sycl = callPackage ./ollama-sycl { };

  oneapi-ccl = callPackage ./oneapi-ccl { };
  # oneapi-dal = callPackage ./oneapi-dal { };
  oneapi-dnn = callPackage ./oneapi-dnn { };
  oneapi-dpl = callPackage ./oneapi-dpl { };
  oneapi-math = callPackage ./oneapi-math { };
  oneapi-math-sycl-blas = callPackage ./oneapi-math-sycl-blas { };
  oneapi-mkl = callPackage ./oneapi-mkl { };
  # oneapi-tbb = callPackage ./oneapi-tbb {};
  oneapi-tbb = pkgs.onetbb;

  open-plc-utils = callPackage ./open-plc-utils { };
  opengothic = callPackage ./opengothic { };
  openmoss-vulkan = callPackage ./openmoss-vulkan { };
  openvino-gpu = callPackage ./openvino-gpu { };
  openvino-tokenizers-gpu = pkgs.openvino-tokenizers.override {
    openvino = self.openvino-gpu;
  };
  openvino-genai-gpu =
    (pkgs.openvino-genai.override {
      openvino = self.openvino-gpu;
      openvino-tokenizers = self.openvino-tokenizers-gpu;
    }).overrideAttrs
      (old: {
        # This fixes a build failure connected to some aggregate destructor
        # in C++20
        cmakeFlags = [ "-DCMAKE_CXX_STANDARD=17" ] ++ old.cmakeFlags;
      });
  oxen = callPackage ./oxen { };
  pla-util = callPackage ./pla-util { };
  proton-cachyos-bin = callPackage ./proton-cachyos-bin { };

  root-archive = callPackage ./root-archive/package.nix { };

  snappea = callPackage ./snappea { };
  spflashtool = callPackage ./spflashtool { };
  spflashtool-v5 = callPackage ./spflashtool-v5 { };
  stable-diffusion-cpp-sycl = callPackage ./stable-diffusion-cpp-sycl { };
  starrydex = callPackage ./starrydex { };

  steamos-manager = callPackage ./steamos-manager { };
  steamos-stubs = callPackage ./steamos-stubs { };

  teamfight-tactics = callPackage ./teamfight-tactics { };
  thinksound-cpp-vulkan = callPackage ./thinksound-cpp-vulkan { };
  tmfs = callPackage ./tmfs { };
  trellis-cpp-vulkan = callPackage ./trellis-cpp-vulkan { };
  trellis-studio = callPackage ./trellis-studio { };

  xdg-desktop-portal-gamescope = callPackage ./xdg-desktop-portal-gamescope { };
  zen-browser-bin = callPackage ./zen-browser-bin { };
}
