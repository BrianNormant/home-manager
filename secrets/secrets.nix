let
	laptop = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFwz+vA7/WJ5rIJe57Wa7FepBchOKEt927fGROKS0LMB";
	desktop = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICoRQkcpX2vEgxm01iJVrDkZ5Mnw2tOHs98qgyJ/dyBf";
	# home-manager activation runs as brian and cannot read the root-only host
	# keys, so the user keys are recipients too; the host keys stay so root can
	# still recover a secret
	brianDesktop = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIO0NPhVAQijKPo4f+3t2ha+P0sgcfJOo9iTwPhpLRKTj";
	brianLaptop = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGjM940DY/Cfc96WuSqcm4UUohJtqhPitYqBYOTL0Obn";
in
{
	"hermes-webapp-auth.age".publicKeys = [ laptop desktop brianDesktop brianLaptop ];
	"hermes-env.age".publicKeys = [ laptop desktop brianDesktop brianLaptop ];
}
