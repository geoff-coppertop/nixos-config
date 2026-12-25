# Backport to v2026.914 of LizardByte/Sunshine#6044 and the main-context part
# of #5774: portal capture listened for a request's Response only after the
# call returned, and on the stream thread queued it on a main context nothing
# ran, so with a saved restore token every stream hung after "Loaded portal
# restore token from disk" (LizardByte/Sunshine#5750). Drop once nixpkgs ships
# a Sunshine release that includes both.
{sunshine}:
sunshine.overrideAttrs (prev: {
  patches = (prev.patches or []) ++ [./sunshine-portal-response-race.patch];
})
