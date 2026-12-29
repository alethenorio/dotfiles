{ pkgs, ... }:

# Host-side setup for streaming to the Steam Frame through its wireless
# adapter (USB 28de:2432, driven by rtw89_8852cu which requires kernel 7.2+).
# Also requires programs.steam.remotePlay.openFirewall for the streaming ports.
#
# Steam manages the adapter's hotspot through NetworkManager, so the
# interface must stay NM-managed.
let
  # Wi-Fi regulatory domain. The kernel default (00) has no 6 GHz band, which
  # the adapter needs.
  regdom = "SE";
in
{
  hardware.wirelessRegulatoryDatabase = true;
  boot.kernelParams = [ "cfg80211.ieee80211_regdom=${regdom}" ];

  # Used by Steam to manage the adapter and by Valve's troubleshooting script.
  environment.systemPackages = [ pkgs.iw ];
}
