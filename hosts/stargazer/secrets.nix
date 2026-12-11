{
  age.secrets = {
    "thomasga/ssh-id-ed25519-stargazer" = {
      file = ../../secrets/thomasga/ssh-id-ed25519-stargazer.age;
      owner = "thomasga";
    };
    "thomasga/nas-smb-credentials" = {
      file = ../../secrets/thomasga/nas-smb-credentials.age;
      owner = "thomasga";
    };
    "thomasga/restic-password".file = ../../secrets/thomasga/restic-password.age;
  };
}
