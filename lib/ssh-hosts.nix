{
  enterprise-d = {
    aliases = ["enterprise-d"];
    # mDNS name (avahi publish is enabled in profiles/common/networking.nix);
    # the bare `enterprise-d` has no DNS record and never resolved.
    hostName = "enterprise-d.local";
    publicKey = null;
    user = "thomasga";
    userPublicKeys = {
      thomasga = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHsT6ghTWV7g27f97zFGPOqvRnnVBocLvL8BCD0QGxVG thomasga@enterprise-d";
    };
  };
  excelsior = {
    aliases = ["excelsior" "excelsior.local"];
    hostName = "excelsior.local";
    publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHrIHWFlPQ9DIQGG5GrghyYAjmLMmPMQGzw+ML8uNpqr";
    user = "thomasga";
    userPublicKeys = {thomasga = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHuovWfG89BTyZhSeMd4av3Eizu8ynNvuxpq7j8+5ldS thomasga@excelsior";};
  };
  reliant = {
    aliases = ["reliant" "reliant.local"];
    hostName = "reliant.local";
    publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHR5Y3Q0/1GiR9iqqJK5C4pUY7CfXgo4qb7HFruMZgdz";
    user = "thomasga";
    userPublicKeys = {thomasga = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOmsSJjqOzYrowRUv5tz6xX6EYj5Gt7F2ml4Y8NKI7EW thomasga@reliant";};
  };
  stargazer = {
    aliases = ["stargazer"];
    hostName = "stargazer.local";
    wakeOnLanMac = "d8:5e:d3:88:19:14";
    publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILgdQQG3zTkS5jVCFHCSX8W6x84TLIVYsX2V0k+QPmil";
    user = "thomasga";
    userPublicKeys = {
      thomasga = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFVbz3mvhIKAcMQZchlo+EQe+9uGFfyELKyr24Gk4pJI thomasga@stargazer";
    };
  };
}
