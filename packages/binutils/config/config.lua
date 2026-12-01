local utils = require("utils")

---@type Config
return {
  crate_locations = {
    "~/workspace/personal/dotfiles/packages/binutils/",
    "~/workspace/personal/dotfiles/local-packages/binutils/",
    "~/workspace/malleatus/shared_binutils",
  },
  tmux = {
    default_session = "dotfiles",

    sessions = {
      {
        name = "dotfiles",
        windows = {
          {
            name = "dotfiles",
            path = "~/workspace/personal/dotfiles",
            command = "nvim",
          },
        },
      },
    },
  },
}
