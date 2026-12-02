{ config, pkgs, ... }:
let
  sshkeys = import ../../secrets/ssh-keys.nix;
in

{
  users.users.ventoux = {
    name = "ventoux";
    isNormalUser = true;
    uid = 1002;
    createHome = true;
    home = "/home/ventoux";
    shell = pkgs.fish;
    openssh.authorizedKeys.keys =
      if builtins.hasAttr "eike" sshkeys then [ sshkeys.eike ] else [ ];
  };

  networking.firewall = {
    allowedTCPPorts = [ 8888 8181 ];
  };

  age.secrets."ventouxdemo-serversecret" = {
    file = ../../secrets/ventouxdemo-serversecret.age;
    owner = "ventouxdemo";
  };
  age.secrets."ventoux-serversecret" = {
    file = ../../secrets/ventoux-serversecret.age;
    owner = "ventoux";
  };

  services.ventouxdemo = {
    enable = true;
    user = "ventouxdemo";
    createDb = true;
    openFirewall = true;
    settings = {
      VENTOUX_BIND_HOST = "0.0.0.0";
      VENTOUX_BIND_PORT = "8181";
      VENTOUX_TASKS_RUNNER_ID = "main-runner";

      VENTOUX_ACTPUB_ACTOR_LOOKUP_REQUIRE_SIGNATURE = "true";

      VENTOUX_SERVER_SECRET_FILE = config.age.secrets."ventouxdemo-serversecret".path;
      VENTOUX_BASE_URI = "https://demo.ventoux.fit";
      VENTOUX_WEBAPP_NAME = "Ventoux Demo";
      VENTOUX_WEBAPP_MAX_FILES_UPLOAD = "5";
      VENTOUX_LOGGING_FORMAT = "short";
      VENTOUX_MAX_UPLOAD_SIZE = "5M";

      VENTOUX_LOGGING_MIN_LEVEL = "Error";
      VENTOUX_LOGGING_LEVELS_NAMES = "ventoux";
      VENTOUX_LOGGING_LEVELS_VENTOUX = "Debug";
      VENTOUX_SIGNUP_MODE = "open";
      VENTOUX_FEDERATION_ENABLED = "true";
      VENTOUX_WEBAPP_AVATAR_DEFAULT_IMAGE = "robohash";
      VENTOUX_WEBAPP_LANDING_PAGE_MESSAGE = ''
        # Hi there 👋!

        This is just a demo instance. You can register and test the app. *All data will eventually reset, though!*
      '';
      VENTOUX_WEBAPP_LANDING_PAGE_MESSAGE_STYLE = "danger";
    };
  };

  systemd.services.reset-ventouxdemo-db = {
    description = "Reset demo PostgreSQL database";
    after = [ "postgresql.service" ];
    requires = [ "postgresql.service" ];

    serviceConfig = {
      Type = "oneshot";
      User = "root";
    };

    path = [ pkgs.postgresql_18 pkgs.systemd ];

    script = ''
      set -eu

      systemctl stop ventouxdemo.service
      trap 'systemctl start ventouxdemo.service' EXIT

      ${pkgs.postgresql_18}/bin/dropdb --if-exists --force ventouxdemo
      ${pkgs.postgresql_18}/bin/createdb --owner=ventouxdemo ventouxdemo
    '';
  };

  systemd.timers.reset-ventouxdemo-db = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "Mon *-*-* 02:00:00";
      Persistent = true;
      Unit = "reset-ventouxdemo-db.service";
    };
  };
}
