{
  flake.nixosModules.headless = {
    services.openssh.enable = true;

    system.autoUpgrade.allowReboot = true;

    boot.loader.systemd-boot.bootCounting.enable = true;
    # Without these, a failed boot hangs instead of rebooting for the next try
    boot.kernelParams = [
      "panic=10"
      "boot.panic_on_fail"
    ];

    # The emergency shell needs a root password, which these machines don't have, so keep booting toward SSH
    systemd.enableEmergencyMode = false;
  };
}
