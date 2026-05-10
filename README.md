# github-cleanup-forks

# Requirement 

[`gh`](https://cli.github.com/)

If not yet autenticated, run

```shell
gh auth refresh -s delete_repo,repo
```
## Linux 
```shell
./mark_forks_for_deletions.sh
``` 

## Windows

```shell
bash ./mark_forks_for_deletions.sh
```

---

mark for deletion

will print links to 

```shell
./mark_forks_for_deletions.sh 
Fork:     https://github.com/k0pernikus/Github-Dark
Upstream: https://github.com/StylishThemes/GitHub-Dark
Mark k0pernikus/Github-Dark for deletion? (y/N): y
Added to deletion list.

Fork:     https://github.com/k0pernikus/is-thirteen
Upstream: https://github.com/jezen/is-thirteen
Mark k0pernikus/is-thirteen for deletion? (y/N): 
```


```shell
 ~  ./delete_marked_forks.sh 
Current Deletion List:
k0pernikus/learnyounode
k0pernikus/hello-world
k0pernikus/xml-stream
k0pernikus/npm-check-updates
k0pernikus/markdown-magic
k0pernikus/us_pres_elec_bot

Confirm deletion? (y/N): y
Deleting k0pernikus/learnyounode...
Deleting k0pernikus/hello-world...
Deleting k0pernikus/xml-stream...
Deleting k0pernikus/npm-check-updates...
Deleting k0pernikus/markdown-magic...
Deleting k0pernikus/us_pres_elec_bot...
Completed.
```

It will store to be deleted forks in

`mark_for_deletion.txt`

it will store protected forks in

`protected_forks.txt`

Any deleted forks name will be stored in:

`deleted_forks.txt`

No backup of the actual fork will be created! This is just and indicator to what was deleted by this tool!

