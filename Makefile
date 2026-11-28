# =============================================================================
#  term-setup: Neovim + LazyVim + 自分用カスタム設定（config/）を make で導入
#
#    make                       ターゲット一覧
#    make install               依存ツール → LazyVim starter → カスタム設定 → プラグイン同期
#    make try                   ~/.config/lazyvim に別環境として導入（既存の nvim 設定は触らない）
#
#  変数:  APPNAME=nvim   導入先（~/.config/$(APPNAME)）。NVIM_APPNAME としても渡す
#         LINK=1         1: config/ を symlink で配置 / 0: コピー
#
#  前提: bash, GNU make（macOS 標準の 3.81 で動くよう .ONESHELL / .SHELLFLAGS は使わない）
#        macOS: Homebrew / Linux: Homebrew または apt
# =============================================================================
SHELL := /bin/bash
.DEFAULT_GOAL := help
.NOTPARALLEL:

APPNAME   ?= nvim
LINK      ?= 1
NVIM_MIN  := 0.11.2
STARTER   := https://github.com/LazyVim/starter

OVERLAY   := $(CURDIR)/config
CONFIG    := $(or $(XDG_CONFIG_HOME),$(HOME)/.config)/$(APPNAME)
DATA      := $(or $(XDG_DATA_HOME),$(HOME)/.local/share)/$(APPNAME)
STATE     := $(or $(XDG_STATE_HOME),$(HOME)/.local/state)/$(APPNAME)
CACHE     := $(or $(XDG_CACHE_HOME),$(HOME)/.cache)/$(APPNAME)
MARKER    := $(CONFIG)/.nvim-setup-managed
GHOSTTY_DIR := $(or $(XDG_CONFIG_HOME),$(HOME)/.config)/ghostty
LOCAL_BIN := $(HOME)/.local/bin
LOCAL_OPT := $(HOME)/.local/opt

UNAME_S   := $(shell uname -s)
UNAME_M   := $(shell uname -m)
ARCH      := $(if $(filter x86_64 amd64,$(UNAME_M)),x86_64,arm64)
SUDO      := $(if $(filter 0,$(shell id -u)),,sudo)
HAS_BREW  := $(shell command -v brew 2>/dev/null)

export PATH         := $(LOCAL_BIN):$(PATH)
export NVIM_APPNAME := $(APPNAME)

# 複数行レシピの先頭に付ける（3.81 には .SHELLFLAGS が無いため）
STRICT := set -euo pipefail;
# vge A B : A >= B なら真（バージョン比較）
#   sort -V は BSD sort で使えない環境があるので awk で比較する
VGE    = vge() { awk -v a="$$1" -v b="$$2" 'BEGIN { split(a, x, "."); split(b, y, "."); \
           for (i = 1; i <= 3; i++) { if (x[i] + 0 > y[i] + 0) exit 0; if (x[i] + 0 < y[i] + 0) exit 1 } exit 0 }'; };
# nvim_ver : インストール済み nvim のバージョン（無ければ空）
NVIM_VER = nvim_ver() { nvim --version 2>/dev/null | head -n1 | grep -Eo '[0-9]+\.[0-9]+\.[0-9]+' || true; };

.PHONY: help install update apply sync check health try try-clean uninstall guard ghostty \
        deps deps-brew deps-apt nvim-bin lazygit-bin tree-sitter-bin

help: ## ターゲット一覧
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) \
	  | awk 'BEGIN {FS = ":.*?## "} {printf "  \033[36m%-11s\033[0m %s\n", $$1, $$2}'
	@echo "  変数: APPNAME=$(APPNAME) LINK=$(LINK)"

# ---------------------------------------------------------------- 全体フロー --
install: deps check apply sync ## 依存ツール + LazyVim + カスタム設定を導入
	@echo
	@echo "完了: $(if $(filter nvim,$(APPNAME)),nvim,NVIM_APPNAME=$(APPNAME) nvim) で起動 → :LazyHealth で確認"
	@echo "Ghostty: make ghostty で設定を配置"

update: guard check apply sync ## カスタム設定を再適用してプラグインを同期

try: ## ~/.config/lazyvim に別環境として導入
	@$(MAKE) --no-print-directory install APPNAME=lazyvim

try-clean: ## make try で入れた別環境を削除
	@$(MAKE) --no-print-directory uninstall APPNAME=lazyvim

# ---------------------------------------------------------------- 依存ツール --
ifneq ($(HAS_BREW),)
deps: deps-brew ## 依存ツールをインストール
else ifeq ($(UNAME_S),Linux)
deps: deps-apt
else
deps:
	@echo "Homebrew が必要です: https://brew.sh"; exit 1
endif

deps-brew:
	brew install neovim git lazygit ripgrep fd fzf curl
	@command -v tree-sitter >/dev/null || brew install tree-sitter-cli
ifeq ($(UNAME_S),Darwin)
	@xcode-select -p >/dev/null 2>&1 || { xcode-select --install; echo "Command Line Tools の導入後に再実行してください"; exit 1; }
	-brew install --cask font-jetbrains-mono-nerd-font
endif

deps-apt: nvim-bin lazygit-bin tree-sitter-bin
	@echo "!! Linux では Nerd Font を自動導入しません"

# apt の neovim は古いので公式バイナリを ~/.local/opt に置く
nvim-bin: | $(LOCAL_BIN)
	$(SUDO) apt-get update -y
	$(SUDO) apt-get install -y git curl ripgrep fd-find fzf build-essential unzip
	@command -v fd >/dev/null || ln -sf "$$(command -v fdfind)" "$(LOCAL_BIN)/fd"
	@$(STRICT) $(VGE) $(NVIM_VER) v=$$(nvim_ver); \
	if [ -n "$$v" ] && vge "$$v" $(NVIM_MIN); then exit 0; fi; \
	tmp=$$(mktemp -d); trap 'rm -rf "$$tmp"' EXIT; \
	echo "==> Neovim stable を $(LOCAL_OPT) に展開"; \
	curl -fsSL https://github.com/neovim/neovim/releases/download/stable/nvim-linux-$(ARCH).tar.gz -o "$$tmp/nvim.tgz"; \
	mkdir -p "$(LOCAL_OPT)"; rm -rf "$(LOCAL_OPT)/nvim-linux-$(ARCH)"; \
	tar -xzf "$$tmp/nvim.tgz" -C "$(LOCAL_OPT)"; \
	ln -sf "$(LOCAL_OPT)/nvim-linux-$(ARCH)/bin/nvim" "$(LOCAL_BIN)/nvim"

lazygit-bin: | $(LOCAL_BIN)
	@$(STRICT) command -v lazygit >/dev/null && exit 0; \
	ver=$$(curl -fsSL https://api.github.com/repos/jesseduffield/lazygit/releases/latest 2>/dev/null \
	  | sed -n 's/.*"tag_name": *"v\([^"]*\)".*/\1/p' || true); \
	[ -n "$$ver" ] || { echo "!! lazygit の最新版を取得できませんでした（スキップ）"; exit 0; }; \
	tmp=$$(mktemp -d); trap 'rm -rf "$$tmp"' EXIT; \
	curl -fsSL "https://github.com/jesseduffield/lazygit/releases/download/v$$ver/lazygit_$${ver}_Linux_$(ARCH).tar.gz" \
	  | tar -xz -C "$$tmp" lazygit; \
	install -m 755 "$$tmp/lazygit" "$(LOCAL_BIN)/lazygit"

tree-sitter-bin: | $(LOCAL_BIN)
	@$(STRICT) command -v tree-sitter >/dev/null && exit 0; \
	if command -v npm >/dev/null; then npm install -g tree-sitter-cli; exit 0; fi; \
	curl -fsSL https://github.com/tree-sitter/tree-sitter/releases/latest/download/tree-sitter-linux-$(if $(filter x86_64,$(ARCH)),x64,arm64).gz \
	  | gunzip > "$(LOCAL_BIN)/tree-sitter"; chmod +x "$(LOCAL_BIN)/tree-sitter"

$(LOCAL_BIN):
	@mkdir -p $@

# ------------------------------------------------------------------- チェック --
check: ## 必要なツールとバージョンを確認
	@$(STRICT) $(VGE) $(NVIM_VER) v=$$(nvim_ver); \
	[ -n "$$v" ] || { echo "ERR nvim が見つかりません（make deps）"; exit 1; }; \
	vge "$$v" $(NVIM_MIN) || { echo "ERR Neovim $(NVIM_MIN) 以上が必要です（現在 $$v）"; exit 1; }; \
	echo " ok nvim $$v"; \
	for t in git lazygit rg fd fzf tree-sitter curl; do \
	  if command -v $$t >/dev/null; then echo " ok $$t"; else echo " !! $$t が見つかりません"; fi; \
	done; \
	command -v cc >/dev/null || echo " !! C コンパイラが見つかりません（treesitter に必要）"

guard:
	@test -f "$(MARKER)" || { echo "ERR $(CONFIG) は未導入です（make install）"; exit 1; }

# ----------------------------------------------------------- LazyVim + 設定 --
# 既存環境を *.bak.<日時> に退避して starter を clone。導入済みなら何もしない
$(MARKER):
	@$(STRICT) ts=$$(date +%Y%m%d-%H%M%S); \
	for d in "$(CONFIG)" "$(DATA)" "$(STATE)" "$(CACHE)"; do \
	  if [ -e "$$d" ] || [ -L "$$d" ]; then mv "$$d" "$$d.bak.$$ts"; echo " ok backup: $$d.bak.$$ts"; fi; \
	done
	git clone --depth 1 $(STARTER) "$(CONFIG)"
	rm -rf "$(CONFIG)/.git"
	touch "$@"

# lazyvim.json は LazyVim が起動時に書き換える（news の記録・:LazyExtras）ので、LINK=1 でも常にコピーする
apply: $(MARKER) ## config/ 以下を ~/.config/$(APPNAME) に配置
	@$(STRICT) cd "$(OVERLAY)"; \
	find . -type f | sed 's|^\./||' | sort | while IFS= read -r f; do \
	  mkdir -p "$(CONFIG)/$$(dirname "$$f")"; rm -f "$(CONFIG)/$$f"; \
	  if [ "$(LINK)" = 1 ] && [ "$$f" != lazyvim.json ]; then ln -s "$(OVERLAY)/$$f" "$(CONFIG)/$$f"; else cp "$(OVERLAY)/$$f" "$(CONFIG)/$$f"; fi; \
	  echo " ok $$f"; \
	done

ghostty: ## Ghostty の設定と背景画像を配置
	@$(STRICT) mkdir -p "$(GHOSTTY_DIR)"; \
	for f in config.ghostty background.jpg; do \
	  dst="$(GHOSTTY_DIR)/$$f"; \
	  if [ -e "$$dst" ] || [ -L "$$dst" ]; then ts=$$(date +%Y%m%d-%H%M%S); mv "$$dst" "$$dst.bak.$$ts"; echo " ok backup: $$dst.bak.$$ts"; fi; \
	  if [ "$(LINK)" = 1 ]; then ln -s "$(CURDIR)/ghostty/$$f" "$$dst"; else cp "$(CURDIR)/ghostty/$$f" "$$dst"; fi; \
	  echo " ok $$dst"; \
	done

sync: ## プラグインを headless で同期（Lazy! sync）
	nvim --headless "+Lazy! sync" +qa

health: ## :checkhealth の結果を health.log に出力
	nvim --headless "+checkhealth" "+w! $(CURDIR)/health.log" +qa
	@echo " → health.log"

uninstall: guard ## このMakefileで入れた環境を削除（*.bak.* は残す）
	rm -rf "$(CONFIG)" "$(DATA)" "$(STATE)" "$(CACHE)"
	@echo "戻すときは $(CONFIG).bak.<日時> を mv してください"
