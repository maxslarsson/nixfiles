{ inputs, ... }:
{
  flake.modules.darwin.base = {
    imports = [ inputs.determinate.darwinModules.default ];

    # 24 GiB, up from the Native Linux Builder's default of 8 GiB
    determinateNix.determinateNixd.builder.memoryBytes = 24 * 1024 * 1024 * 1024;

    # The installer wrote these files, so let the first switch replace them.
    # The old nix.custom.conf only set a builder for a Linux VM that no longer runs
    environment.etc = {
      "nix/nix.custom.conf".knownSha256Hashes = [
        "0265bb1739fb92b4745436180ff212a724a935ec8a82d152f2d0e4b432e72b03"
      ];
      "determinate/config.json".knownSha256Hashes = [
        "5390da73d4a09ccca4f1ee6e20851d56369cd7717f2cfe42490e0701cd86664a"
      ];
    };
  };
}
