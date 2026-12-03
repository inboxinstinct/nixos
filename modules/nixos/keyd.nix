# Ctrl + mouse buttons for virtual desktops. keyd shares Ctrl state between the
# keyboards and the G703 because they're in one config; plain buttons are untouched.
# Emergency exit if input ever breaks: hold Backspace+Escape+Enter.
{
  services.keyd = {
    enable = true;
    keyboards.default = {
      ids = [
        "*"
        "m:046d:4086"
      ]; # all keyboards + Logitech G703
      settings.control = {
        mouse1 = "C-M-left"; # Ctrl+Mouse4: desktop left
        mouse2 = "C-M-right"; # Ctrl+Mouse5: desktop right
        mouseback = "C-M-left";
        mouseforward = "C-M-right";
        # Ctrl+Middle: Grid View (all desktops). Emits Ctrl+Meta+G, bound in home/adam/plasma,
        # rather than Meta+G: dropping the held Ctrl to send Meta+G raced with KWin and often missed.
        middlemouse = "C-M-g";
      };
    };
  };
}
