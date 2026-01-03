M := .cache/makes
$([ -d $M ] || git clone -q https://github.com/makeplus/makes $M)
include $M/init.mk
include $M/shellcheck.mk
include $M/clean.mk
include $M/shell.mk

MAKES-CLEAN := \
  test/commands/stderr \
  test/commands/stdout \

NAME = git-hub
LIB = lib
LIBS = \
  $(shell find $(LIB) -type f) \
  $(shell find $(LIB) -type l) \

DOC = doc/$(NAME).swim
MAN = $(MAN1)/$(NAME).1
MAN1 = man/man1
EXT = $(LIB)/$(NAME).d
EXTS = \
  $(shell find $(EXT) -type f) \
  $(shell find $(EXT) -type l) \

SHARE = share

SHELL-SCRIPTS := \
  lib/git-hub \
  $(wildcard lib/git-hub.d/git-hub-*) \
  $(shell find test -maxdepth 1 -type f | \
          xargs grep -l '/usr/bin/env bash' | \
          sort) \

# XXX Using sed for now. Would like to use bash or make syntax.
# If GIT_EXEC_PATH is set, `git --exec-path` will contain that appended to the
# front. We just want the path where git is actually installed:
INSTALL_LIB ?= $(shell git --exec-path | sed 's/.*://')
INSTALL_CMD ?= $(INSTALL_LIB)/$(NAME)
INSTALL_EXT ?= $(INSTALL_LIB)/$(NAME).d
INSTALL_MAN1 ?= $(shell git --man-path | sed 's/.*://')/man1

SHELLCHECK-CMD := shellcheck --rcfile=$(ROOT)/.shellcheckrc


default::
	@#printf '%s\n' $(SHELL-SCRIPTS)

.PHONY: test
test: test-unit test-shellcheck

test-unit:
ifeq ($(shell which prove),)
	@echo '`make test` requires the `prove` utility'
	@exit 1
endif
	prove $(PROVEOPT:%=% )test/

test-shellcheck: $(SHELLCHECK)
	@if $(SHELLCHECK-CMD) $(SHELL-SCRIPTS); then \
	  echo "shellcheck PASSED"; \
	else \
	  echo "shellcheck FAILED: $$($(SHELLCHECK-CMD) $(SHELL-SCRIPTS) | \
	    grep ^In | wc -l) times"; \
	fi

install: install-lib install-doc

install-lib: $(DESTDIR)$(INSTALL_EXT)
	install -C -m 0755 $(LIBS) $(DESTDIR)$(INSTALL_LIB)/
	install -d -m 0755 $(DESTDIR)$(INSTALL_EXT)/
	install -C -m 0755 $(EXTS) $(DESTDIR)$(INSTALL_EXT)/

install-doc:
	install -d -m 0755 $(DESTDIR)$(INSTALL_MAN1)
	install -C -m 0644 $(MAN) $(DESTDIR)$(INSTALL_MAN1)

uninstall: uninstall-lib uninstall-doc

uninstall-lib:
	rm -f $(DESTDIR)$(INSTALL_CMD)
	rm -fr $(DESTDIR)$(INSTALL_EXT)

uninstall-doc:
	rm -f $(DESTDIR)$(INSTALL_MAN1)/$(NAME).1

$(DESTDIR)$(INSTALL_EXT):
	mkdir -p $@

##
# Build rules:

update: doc compgen

doc: $(MAN) ReadMe.pod
	perl tool/generate-help-functions.pl $(DOC) > \
	    $(EXT)/help-functions.bash

compgen:
	perl tool/generate-completion.pl bash $(DOC) $(LIB)/git-hub > \
	    $(SHARE)/completion.bash
	perl tool/generate-completion.pl zsh $(DOC) $(LIB)/git-hub > \
	    $(SHARE)/zsh-completion/_git-hub

$(MAN1)/%.1: doc/%.swim swim-check
	swim --to=man $< > $@

ReadMe.pod: $(DOC) swim-check
	swim --to=pod --complete --wrap $< > $@

swim-check:
	@# Need to assert Swim and Swim::Plugin::badge are installed

#------------------------------------------------------------------------------
# BPAN Rules
#------------------------------------------------------------------------------
BPAN_INSTALL_LIB=$(shell bpan env BPAN_LIB)
BPAN_INSTALL_EXT ?= $(BPAN_INSTALL_LIB)/$(NAME).d
BPAN_INSTALL_MAN1=$(shell bpan env BPAN_MAN1)

bpan-install:
	install -C -m 0755 $(LIB) $(BPAN_INSTALL_LIB)/
	install -d -m 0755 $(BPAN_INSTALL_EXT)/
	install -C -m 0755 $(EXTS) $(BPAN_INSTALL_EXT)/
	install -d -m 0755 $(BPAN_INSTALL_MAN1)
	install -C -m 0644 $(MAN) $(BPAN_INSTALL_MAN1)
