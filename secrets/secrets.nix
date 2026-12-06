let
  vms = {
    kalamos = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICkpXIpCy92uN5YPj2dnBJ6S/7fahGQT231coVya14PK";
    poros = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMRKSE0djYyRnHhMfjzVxM/zHRT53Qq8SsIj1gmmLPG2";
  };
  machines = {
    kalamos = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIr4L3YzKx+ANQTuHr83wboZtyt5qG1RySO0+Ac4miJF";
    poros_old = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMdBVWc3Y6DElS2urnfC5l0gwLX+dSheIQhkZI6Q3Jjk";
    poros = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILuI6EAuBvZwS45tUk0+QmqQyVt4MRX4xWp2yQTPAywD";
    limnos = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJN+u9NtD+TQpK22raOl9dUtbQZH8xBPSXokCicMrXZf";
    icaria = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIE825nUidncMotX1FiqetvXPB12qgqDOaGxrmaqSBjsm";
  };

  sshkeys = import ./ssh-keys.nix;

  systems = (builtins.attrValues machines) ++ (builtins.attrValues vms);
  users = [ sshkeys.eike sshkeys.eike-nopw ];
in
{
  "dsc-watch-config.age".publicKeys = users ++ systems;
  "dsc-watch-int.age".publicKeys = users ++ systems;
  "proxy.age".publicKeys = users ++ systems;

  "eike.age".publicKeys = systems ++ [ sshkeys.eike sshkeys.eike-nopw ];

  "ventouxdemo-serversecret.age".publicKeys = [ machines.kalamos sshkeys.eike ];
  "ventoux-serversecret.age".publicKeys = [ machines.kalamos sshkeys.eike];
  "ventoux-invite.age".publicKeys = [ machines.kalamos sshkeys.eike];
}
