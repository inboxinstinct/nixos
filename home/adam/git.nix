{ pkgs, ... }:

{
  programs.git = {
    enable = true;
    settings = {
      user.name = "Adam";
      user.email = "166318471+inboxinstinct@users.noreply.github.com";
      init.defaultBranch = "main";
      pull.rebase = true;
      # Use gh for GitHub auth (replaces the store path gh wrote into ~/.gitconfig).
      # The private `bubbles` flake input is fetched through this too.
      credential."https://github.com".helper = [
        ""
        "!${pkgs.gh}/bin/gh auth git-credential"
      ];
      credential."https://gist.github.com".helper = [
        ""
        "!${pkgs.gh}/bin/gh auth git-credential"
      ];
    };
  };
}
