{ config, pkgs, ... }:
let
  sshkeys = import ../../secrets/ssh-keys.nix;
  ventouxpkg = pkgs.ventoux.overrideAttrs (final: prev: {
    src = pkgs.fetchurl {
      url = "http://eknet.org/pkgs/ventoux-0.4.0-13-13f155d.zip";
      sha256 = "01lbyfw90mcv5kc22gdf3bgd2absaykw1vf265s5v9v84hlf6pb4";
    };
  });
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
  users.groups = {
    "ventoux" = {};
  };

  age.secrets."ventouxdemo-serversecret" = {
    file = ../../secrets/ventouxdemo-serversecret.age;
    owner = "ventouxdemo";
  };
  age.secrets."ventoux-serversecret" = {
    file = ../../secrets/ventoux-serversecret.age;
    owner = "ventoux";
  };
  age.secrets."ventoux-invite" = {
    file = ../../secrets/ventoux-invite.age;
    owner = "ventoux";
  };

  services.ventoux = {
    enable = true;
    user = "ventoux";
    package = ventouxpkg;
    createUser = false;
    createDb = true;
    openFirewall = true;
    settings = {
      VENTOUX_BIND_HOST = "0.0.0.0";
      VENTOUX_BIND_PORT = "8888";
      VENTOUX_TASKS_RUNNER_ID = "main-runner";
      VENTOUX_POSTGRES_HOST="/var/run/postgresql";
      VENTOUX_POSTGRES_USER="ventoux";
      VENTOUX_POSTGRES_DATABASE="ventoux";
      VENTOUX_BASE_URI = "https://ventoux.fit";
      VENTOUX_SERVER_SECRET_FILE = config.age.secrets."ventoux-serversecret".path;
      VENTOUX_SIGNUP_MODE_FILE = config.age.secrets."ventoux-invite".path;
      VENTOUX_WEBAPP_NAME = "Ventoux";
      VENTOUX_TASKS_CONCURRENT="1";
      VENTOUX_TIMEZONE="Europe/Berlin";
      VENTOUX_WEBAPP_MAX_FILES_UPLOAD="50";

      VENTOUX_LOGGING_FORMAT = "short";
      VENTOUX_LOGGING_MIN_LEVEL = "Error";
      VENTOUX_LOGGING_LEVELS_NAMES = "ventoux";
      VENTOUX_LOGGING_LEVELS_VENTOUX = "Info";

      VENTOUX_FEDERATION_ENABLED = "true";
      VENTOUX_ACTPUB_ACTOR_LOOKUP_REQUIRE_SIGNATURE = "true";

      VENTOUX_WEBAPP_AVATAR_DEFAULT_IMAGE = "monsterid";
      VENTOUX_WEBAPP_LANDING_PAGE_MESSAGE = ''
        # Welcome 👋

        Ventoux is decentralized, so no matter where you create your
        account, you'll be able to follow anyone on this server. This
        instance is invite-only.

        You can check <https://demo.ventoux.fit> for a demo site with open
        registration. A good place to play around.
        Or you can also [self-host](https://codeberg.org/eikek/ventoux/src/branch/main/docs/setup.md) it!
      '';
      VENTOUX_WEBAPP_LANDING_PAGE_MESSAGE_STYLE = "info";
    };
  };

  services.ventouxdemo = {
    enable = true;
    user = "ventouxdemo";
    package = ventouxpkg;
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
