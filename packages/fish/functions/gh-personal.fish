function gh-personal --description "Use the personal GitHub account in this shell"
    # Point gh at the personal identity's config directory, from
    # packages/identity/identities. It holds one account, so there is nothing
    # to switch. On a new machine, follow with: gh auth login
    # (choose HTTPS; scripts/stack clones over HTTPS with this account)
    __gh_use_identity personal
end
