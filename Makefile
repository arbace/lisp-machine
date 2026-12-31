# A familiar interface to the machine, nothing more: each target runs a script of bin/, which holds the logic. `make help` lists them.
.PHONY: help check run words serve outside net-tests own-kernel numbers kept tty host check-makefile

help: ## this list
	@grep -E '^[a-z0-9-]+:.*## ' $(MAKEFILE_LIST) | sed 's/:.*## /\t/' | expand -t 18

check: check-makefile ## the checks: every judge over the committed records with its controls, and a table (light, no guest)
	bin/check

tty: ## you type at the prompt of a machine whose first and only program is Arbace; (halt) ends it (needs /dev/kvm and a kernel: bin/own-kernel or bin/gcc-kernel)
	bin/boot-user tty

run: ## a session typed and judged against results/user/session.txt
	bin/boot-user run

words: ## the everyday words and the editor, what they refuse too, typed and judged
	bin/boot-user words

serve: ## a second prompt, services, orphans, the network inside the machine, typed and judged (minutes)
	bin/boot-user serve

outside: ## a network card, and behind it an outside invented in the monitor: names, 64 MiB, refusals; nothing leaves this host (alp's kernel: bin/gcc-kernel alp net-modules)
	bin/boot-user outside

net-tests: ## the monitor's network without a guest: one fault at a time put into its code, each must be told (minutes; TamaGo's Go)
	test/net-mutants

kept: ## the disk that `make tty` keeps, tried in guests: a pulled plug, kills, two at once, older disks (minutes)
	bin/boot-user kept

host: ## the words, the prompts and the services on this host, without a guest, with their controls
	bin/user-words
	bin/user-words --controls
	bin/user-prompt
	bin/user-prompt --controls
	bin/user-serve

own-kernel: ## the machine's kernel from its configuration file, by Arbace's own tools alone (many hours)
	bin/own-kernel all

numbers: ## the numbers of README.md, written again from the records
	bin/numbers

check-makefile: ## every bin/ script this Makefile runs exists and is executable
	@st=0; for s in $$(sed -n 's/^\t-\{0,1\}\(bin\/[a-z0-9-]*\).*/\1/p' $(MAKEFILE_LIST) | sort -u); do \
	  [ -x "$$s" ] || { echo "Makefile: $$s is missing or not executable"; st=1; }; done; \
	[ $$st = 0 ] && echo "Makefile: every script it runs exists"; exit $$st
