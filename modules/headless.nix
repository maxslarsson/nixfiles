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

    # Nobody is at the console to use the emergency shell, so keep booting toward SSH
    systemd.enableEmergencyMode = false;

    boot.loader.grub.splashImage = null;
  };
}
