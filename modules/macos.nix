{
  flake.darwinModules.macos =
    { config, lib, ... }:
    {
      # Enable Touch ID authentication for sudo
      security.pam.services.sudo_local.touchIdAuth = lib.mkDefault true;

      system.defaults = {
        NSGlobalDomain = lib.mkDefault {
          InitialKeyRepeat = 10;
          KeyRepeat = 2;
          ApplePressAndHoldEnabled = false;

          AppleInterfaceStyle = "Dark";
          NSAutomaticCapitalizationEnabled = false;
          NSAutomaticPeriodSubstitutionEnabled = false;
          NSAutomaticQuoteSubstitutionEnabled = false;
          NSAutomaticSpellingCorrectionEnabled = false;
          NSNavPanelExpandedStateForSaveMode = true;
          NSNavPanelExpandedStateForSaveMode2 = true;
          PMPrintingExpandedStateForPrint = true;
          PMPrintingExpandedStateForPrint2 = true;
        };
        controlcenter = lib.mkDefault {
          BatteryShowPercentage = true;
        };
        menuExtraClock = lib.mkDefault {
          ShowSeconds = true;
        };
        screencapture = lib.mkDefault {
          disable-shadow = true;
          location = "${config.users.users.${config.system.primaryUser}.home}/Desktop/Screenshots";
        };
        trackpad = lib.mkDefault {
          Clicking = true;
        };
        finder = lib.mkDefault {
          AppleShowAllExtensions = true;
          FXDefaultSearchScope = "SCcf"; # Default to current folder
          FXEnableExtensionChangeWarning = false;
          FXPreferredViewStyle = "Nlsv"; # Default to list view in Finder windows
          FXRemoveOldTrashItems = true; # Remove items in trash after 30 days
          NewWindowTarget = "Home";
          QuitMenuItem = true;
          ShowPathbar = true;
          ShowStatusBar = true;

          ShowExternalHardDrivesOnDesktop = false;
          ShowHardDrivesOnDesktop = false;
          ShowMountedServersOnDesktop = false;
          ShowRemovableMediaOnDesktop = false;
        };
        screensaver = {
          askForPassword = true;
          askForPasswordDelay = 0; # 0 seconds = immediately
        };
        dock = lib.mkDefault {
          appswitcher-all-displays = true;
          orientation = "right";
          tilesize = 16;
          autohide = true;
          persistent-apps = [ ];
          persistent-others = [ ];
          show-process-indicators = false;
          show-recents = false;
        };
        CustomUserPreferences = {
          "com.apple.desktopservices" = {
            # Avoid creating .DS_Store files on network or USB volumes
            DSDontWriteNetworkStores = true;
            DSDontWriteUSBStores = true;
          };
          "com.apple.print.PrintingPrefs" = {
            # Automatically quit printer app once the print jobs complete
            "Quit When Finished" = true;
          };
          "com.apple.SoftwareUpdate" = {
            AutomaticCheckEnabled = true;
            # Check for software updates daily, not just once per week
            ScheduleFrequency = 1;
            # Download newly available updates in background
            AutomaticDownload = 1;
            # Install System data files & security updates
            CriticalUpdateInstall = 1;
          };
          "com.apple.TimeMachine".DoNotOfferNewDisksForBackup = true;
          # Prevent Photos from opening automatically when devices are plugged in
          "com.apple.ImageCapture".disableHotPlug = true;
          # Turn on app auto-update
          "com.apple.commerce".AutoUpdate = true;
        };
      };
    };
}
