function gh-work --description "Use the work GitHub account in this shell"
    # Point gh at the work identity's config directory, from
    # packages/identity/identities. It holds one account, so there is nothing
    # to switch. On a new machine, follow with: gh auth login
    # (choose the protocol your employer uses)
    __gh_use_identity work
end
