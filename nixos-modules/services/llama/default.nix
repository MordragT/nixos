{
  inputs,
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.mordrag.services.llama;

  # pkg = pkgs.llama-cpp-sycl;
  # pkg = pkgs.llama-cpp-openvino;
  # pkg = pkgs.llama-cpp-vulkan;
  pkg = inputs.llama-cpp.packages.${pkgs.stdenv.hostPlatform.system}.vulkan;

  settings = {
    # ------------------------------------------------------
    # Mellum 2.1
    # ------------------------------------------------------

    hf-repo = "Myric/Mellum2.1-12B-A2.5B-Thinking-APEX-GGUF";
    hf-file = "Mellum2.1-12B-A2.5B-Thinking-APEX-3.7bpw.gguf";
    spec-type = "ngram-map-k4v";
    spec-ngram-map-k4v-size-m = 12;

    # ------------------------------------------------------
    # Qwen 4
    # ------------------------------------------------------

    #     hf-repo = "unsloth/Qwen4-35B-A3B-GGUF:UD-IQ4_XS";
    #
    #     # MoE expert caching
    #     moe-cache-fit = true;
    #
    #     # MTP
    #     spec-type = "draft-mtp";
    #     spec-draft-n-max = 1;
    #
    #     # Text only
    #     no-mmproj = true;

    # ------------------------------------------------------
    # Ternary Bonsai 2.5
    # ------------------------------------------------------

    # hf-repo = "prism-ml/Ternary-Bonsai-2.5-27B-GGUF:TQ1_0";
    # spec-type = "draft-mtp";

    # ------------------------------------------------------

    sleep-idle-seconds = 5 * 60;
    log-verbosity = 4;

    cache-type-k = "iq4_nl";
    cache-type-v = "iq4_nl";

    # Disable host-side prompt-state caching
    cache-ram = 0;

    # Single user inference
    parallel = 1;

    # no-kv-offload = true; # do not offload cache to gpu
    fit-target = 1024;

    flash-attn = "on";

    inherit (cfg) port;
  }
  // lib.optionalAttrs (cfg.device != null) {
    inherit (cfg) device;
  };
in
{
  options.mordrag.services.llama = {
    enable = lib.mkEnableOption "Llama";

    port = lib.mkOption {
      description = "LLaMA C++ HTTP Port";
      type = lib.types.port;
    };

    device = lib.mkOption {
      description = "The device to run LLaMA.CPP on.";
      type = with lib.types; nullOr str;
      default = null;
    };
  };

  config = lib.mkIf cfg.enable {
    # The service uses dynamic user, therefore `private`
    mordrag.state.keep = [
      "/var/lib/private/llama-cpp"
      "/var/cache/private/llama-cpp"
    ];

    services = {
      llama-cpp = {
        enable = true;
        package = pkg;
        inherit settings;
      };

      caddy.virtualHosts."llama.${config.networking.domain}".extraConfig = ''
        import cloudflare
        encode zstd
        reverse_proxy :${toString cfg.port}
      '';
    };
  };
}
