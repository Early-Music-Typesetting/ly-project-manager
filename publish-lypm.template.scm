;;
;; 1) Assert
;;
;; Does git exists?
(assert? "git rev-parse --show-toplevel" "Git repository has not been initialized.")
;; Has everything been committed?
(empty? "git diff HEAD --name-only" "Some changes were not commited." "Cannot run script.")
;; Did all the tests passed?
(warn! "Test result verification not yet implemented.")
;; Does remote repo exists?
(not-empty? "git remote -v" "Remote repository not set." "Cannot run script.")
;; Does the tag already exists?
(empty? "git tag -l v\"$LYPM_VERSION\"" "The tag is already set." "Cannot run script.")
;; Does the remote responds?
(assert? "git ls-remote" "Remote repository does not respond.")
;;
;; 2) Publish!
;;
;; Create tag and push to remote.
"git tag -a v\"$LYPM_VERSION\""
"git push && git push origin tag v\"$LYPM_VERSION\""
