{
  services.avahi = {
    enable = true;
    nssmdns4 = true;
    openFirewall = true;

    # https://github.com/avahi/avahi/issues/117: an IPv6 address withdrawn mid-probe self-conflicts the hostname (<host>-2); publish-aaaa-on-ipv4 too, or avahi 0.8 still creates the IPv6 interface and its records.
    settings.server.use-ipv6 = false;

    settings.publish = {
      disable-publishing = false;
      publish-addresses = true;
      publish-aaaa-on-ipv4 = false;
    };
  };
}
