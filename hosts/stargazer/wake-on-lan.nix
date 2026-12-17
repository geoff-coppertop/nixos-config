# Wake from suspend on a magic packet. Clients send one before `ssh
# stargazer` (wakeOnLanMac in lib/ssh-hosts.nix).
{
  networking.interfaces.eno1.wakeOnLan.enable = true;
}
