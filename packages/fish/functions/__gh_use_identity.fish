function __gh_use_identity -a name --description "Point gh at an identity's config directory until mise next sets it"
    # This file is linked from the dotfiles repo, so the script is three
    # directories up from the real path of the file that defines it.
    set -l file (path resolve (functions --details __gh_use_identity))
    set -l script (path dirname $file)/../../../scripts/identity
    set -l dir ($script gh-dir $name); or return 1
    set -gx GH_CONFIG_DIR $dir
    echo "gh now uses $GH_CONFIG_DIR ($name) until the next directory with an identity"
end
