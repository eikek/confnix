{ config, pkgs, ... }:

{
  users.groups.plugdev = {};

  services.udev.extraRules = ''
    SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", MODE="0660", GROUP="plugdev"
  '';

  environment.systemPackages = [ pkgs.usbutils pkgs.go-mtpfs pkgs.mtp-mount ];
}
