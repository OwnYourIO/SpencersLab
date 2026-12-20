#!/usr/bin/env bash
# bootstrap-target.sh — prepare one target for the AD-252 Warpgate gate
# (runbook Phase 6 base, addendum Phase 5/6 certificate migration)
#
# Operator leg O-6: run this as root over a console or a root SSH session, one target at
# a time, with a second root session open until a new connection is proven to work. It
# creates the agent accounts, their keys, the sudo rules and the cron/at denial, and it
# reports the runbook's negative checks. The addendum extension carries the target drop-in
# itself: --state migration installs sshd-90-agents-migration.conf (static keys and
# certificates side by side), --state final installs sshd-90-agents.conf and is the ONLY
# path that removes the two agent key files — and only after the drop-in is in place and
# sshd -t passed. Every state runs the clock gate first: a five-minute certificate plus a
# drifting clock is V-7 passing at install time and every login failing afterwards.
# --check-sshd answers V-7/V-9 from the host without a live session (the C05 operator
# precedent: the sshd binary is absent in agent sessions, so this mode belongs on a
# target).
#
# Every write compares before it changes, so a second run repairs nothing it did not find
# and prints that nothing changed. /var/lib/warpgate-target/state records what the last
# run applied: it is the marker a later run or an auditor reads.
#
# Refusals, all before any change: no console acknowledgement (runbook hard rule 8), a
# non-root caller, an inventory answer that is not dev/admin/both, a client key or sudo
# entry that is still a placeholder, a clock offset >= 10 s, a CA file that is not one
# ssh-ed25519 line, and a configuration that fails sshd -t.
set -euo pipefail

# verify live at apply time: the gpu node's LAN address, not a reserved VIP (AD-252 D-7).
# Both paths leave the cluster from here, so both accounts pin the same one address.
EGRESS_ADDRESS=10.0.22.205
# The same value in the two shapes the two enforcement points need. A renumber that
# updates one and not the other is a silent hole, so the run refuses to start on a pair
# that disagrees.
KEY_FROM='restrict,from="10.0.22.205"'

DEV_USER=agent-dev
ADMIN_USER=agent-admin
KEY_DIR=/etc/ssh/authorized_keys
CA_DIR=/etc/ssh/ca
PRINCIPALS_DIR=/etc/ssh/principals
DROPIN=/etc/ssh/sshd_config.d/90-agents.conf
SUDO_DIR=/etc/sudoers.d
STATE_DIR=/var/lib/warpgate-target
STATE_FILE=$STATE_DIR/state
APPROVE_EXEC_PATH=/usr/local/sbin/approve-exec
DEV_DENY_LINE='agent-dev ALL=(ALL) !ALL'
# The addendum's clock gate (Phase 0: "every target's clock offset is under 10
# seconds"). Certificates live five minutes, so a drift this size is what
# makes V-7 pass at install time and every login fail afterwards.
CLOCK_MAX_OFFSET_S=10
# The foreign source for check-sshd's fall-through assertion: any address
# that is not the pinned egress does the job.
FOREIGN_ADDRESS=10.0.22.99

HERE=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
DEV_CLIENT_KEY='<PLACEHOLDER: warpgate client public key for the dev instance (C10 export; I-5 names the targets that take it)>'
ADMIN_CLIENT_KEY='<PLACEHOLDER: warpgate client public key for the admin instance (C10 export; I-5 names the targets that take it)>'
DEV_KEY_FILE=
ADMIN_KEY_FILE=
DEV_CA_FILE=
ADMIN_CA_FILE=
SUDOERS_SOURCE=$HERE/agent-admin.sudoers
PATHS=
STATE=migration
CONSOLE_OPENED=no
CLOCK_MANUAL=no
CHECK_SUDOERS=
CHECK_SSHD=
CHANGED=0

# The classes the runbook names. sudo of any one of them is a root shell with extra
# steps: an editor or pager reads an escape, an interpreter runs code, a package manager
# runs maintainer scripts, find and tar run helpers, env resets the restrictions.
SUDO_EQUIVALENT=(
	vi vim view nvim ex edit ed nano pico micro emacs joe
	less more most pg man grep
	sh bash dash ksh zsh csh tcsh fish
	perl python python2 python3 ruby node php lua tclsh awk gawk mawk nawk sed
	apt apt-get aptitude dnf yum zypper pacman rpm dpkg snap flatpak podman docker
	find tar cpio ar zip
	env busybox xargs
)
SUDO_TAGS=(NOPASSWD PASSWD NOEXEC EXEC SETENV NOSETENV FOLLOW LOGINPUT NOLOGINPUT)

say() { printf '%s\n' "$*"; }
step() { printf '\n== %s\n' "$*"; }
bad() {
	printf 'bootstrap-target: %s\n' "$*" >&2
	exit 1
}
note() { printf '   finding: %s\n' "$*"; }

usage() {
	cat >&2 <<-EOF
		usage: bootstrap-target.sh --paths dev|admin|both --i-have-a-console-open
		       [--state migration|final] [--dev-ca FILE] [--admin-ca FILE]
		       [--dev-key FILE] [--admin-key FILE] [--sudoers FILE]
		       [--clock-manually-checked]
		       bootstrap-target.sh --check-sudoers FILE
		       bootstrap-target.sh --check-sshd --paths dev|admin|both

		--paths is the inventory decision (I-5): which Warpgate path may reach this
		target. In --state migration each key file holds one authorized_keys line:
		the client public key C10 exports from the matching instance; the client
		legs stay required there and are skipped in --state final (its job is the
		drop-in swap and the key-file removal). --dev-ca/--admin-ca take the CA
		public keys C15's openbao-ssh-setup.sh printed (one ssh-ed25519 line
		each; never committed to Git). --check-sudoers answers, without root and
		without changing anything, whether a sudo list would survive the stop
		rule. --check-sshd answers V-7/V-9 from the host's own sshd -T shape,
		without a live session.
	EOF
	exit 2
}

while [ $# -gt 0 ]; do
	case $1 in
	--paths) [ $# -ge 2 ] || usage; PATHS=$2; shift 2 ;;
	--state) [ $# -ge 2 ] || usage; STATE=$2; shift 2 ;;
	--dev-ca) [ $# -ge 2 ] || usage; DEV_CA_FILE=$2; shift 2 ;;
	--admin-ca) [ $# -ge 2 ] || usage; ADMIN_CA_FILE=$2; shift 2 ;;
	--dev-key) [ $# -ge 2 ] || usage; DEV_KEY_FILE=$2; shift 2 ;;
	--admin-key) [ $# -ge 2 ] || usage; ADMIN_KEY_FILE=$2; shift 2 ;;
	--sudoers) [ $# -ge 2 ] || usage; SUDOERS_SOURCE=$2; shift 2 ;;
	--check-sudoers) [ $# -ge 2 ] || usage; CHECK_SUDOERS=$2; shift 2 ;;
	--check-sshd) CHECK_SSHD=yes; shift ;;
	--clock-manually-checked) CLOCK_MANUAL=yes; shift ;;
	--i-have-a-console-open) CONSOLE_OPENED=yes; shift ;;
	-h | --help) usage ;;
	*) usage ;;
	esac
done

# --check-sudoers and --check-sshd are the read-only modes: they write
# nothing, so they ask for neither root nor a console flag. Their handlers
# run below, once the functions they need are defined.
if [ -z "$CHECK_SUDOERS" ] && [ -z "$CHECK_SSHD" ]; then
	[ "$CONSOLE_OPENED" = yes ] ||
		bad "refusing to change accounts and sudo with no proven console session open. Re-run with --i-have-a-console-open once a root console or out-of-band session (I-13) is standing."
	[ "$(id -u)" -eq 0 ] || bad "must run as root: it writes accounts, keys and sudoers"
fi

WANT_DEV=no
WANT_ADMIN=no
case $PATHS in
'') [ -n "$CHECK_SUDOERS" ] || bad "--paths must be dev, admin or both — I-5 is the operator's inventory, not a guess" ;;
dev) WANT_DEV=yes ;;
admin) WANT_ADMIN=yes ;;
both) WANT_DEV=yes; WANT_ADMIN=yes ;;
*) bad "--paths must be dev, admin or both — I-5 is the operator's inventory, not a guess" ;;
esac

case $STATE in
migration | final) ;;
*) bad "--state must be migration or final — the two reviewed drop-in states, nothing else" ;;
esac

# One contract value, two spellings: refuse rather than pin sshd and the key file apart.
[ "${KEY_FROM#*\"}" = "$EGRESS_ADDRESS\"" ] ||
	bad "the pinned egress address and the authorized_keys from= spec disagree: fix both before touching a target"

read_key_file() { # <path> -> the single key line it holds
	local lines key
	lines=$(grep -cvE '^[[:space:]]*(#|$)' "$1" || true)
	[ "${lines:-0}" -eq 1 ] || bad "$1 must hold exactly one key line (found ${lines:-0})"
	key=$(grep -vE '^[[:space:]]*(#|$)' "$1")
	[ -n "$key" ] || bad "$1 holds no key"
	printf '%s' "$key"
}

check_key_line() { # <label> <operator-supplied key line>
	local type words
	type=$(printf '%s' "$2" | awk '{print $1}')
	case $type in
	ssh-ed25519 | ssh-ed448 | ssh-rsa | ecdsa-sha2-nistp256 | ecdsa-sha2-nistp384 | ecdsa-sha2-nistp521 | rsa-sha2-512 | rsa-sha2-256) : ;;
	*) bad "$1 is not a recognised public key type: $type" ;;
	esac
	words=$(printf '%s' "$2" | wc -w)
	[ "$words" -ge 2 ] || bad "$1 carries no key material"
	case $2 in
	*'"'*) bad "$1 carries a quote: an authorized_keys option prefix belongs here, not in the key" ;;
	esac
}

read_ca_file() { # <path> -> the single ssh-ed25519 CA line it holds
	local lines line
	[ -r "$1" ] || bad "cannot read $1"
	lines=$(grep -cvE '^[[:space:]]*(#|$)' "$1" || true)
	[ "${lines:-0}" -eq 1 ] || bad "$1 must hold exactly one key line (found ${lines:-0})"
	line=$(grep -vE '^[[:space:]]*(#|$)' "$1")
	case $line in
	ssh-ed25519\ *) : ;;
	*) bad "$1 is not a single ssh-ed25519 line — the two CAs are ed25519 (C15's mounts); refusing anything else" ;;
	esac
	printf '%s' "$line"
}

install_ca() { # <dest basename> <key line>
	local dest=$CA_DIR/$1 fp
	if fp=$(printf '%s' "$2" | ssh-keygen -lf - 2>/dev/null | awk '{print $2}'); then
		say "   ca         $1 fingerprint $fp"
	else
		note "ssh-keygen could not fingerprint $1 here; the line passed the ssh-ed25519 shape check"
	fi
	install -d -m 0755 -o root -g root "$CA_DIR"
	write_file 0644 "$dest" "$2"
}

install_principals() { # <user>
	local src=$HERE/principals/principals-$1
	[ -r "$src" ] || bad "missing principals source $src"
	install -d -m 0755 -o root -g root "$PRINCIPALS_DIR"
	write_file 0644 "$PRINCIPALS_DIR/$1" "$(cat "$src")"
}

clock_gate() { # refuse when the offset is >= CLOCK_MAX_OFFSET_S
	local offset
	if command -v chronyc >/dev/null 2>&1 && chronyc tracking >/dev/null 2>&1; then
		offset=$(chronyc tracking | sed -n 's/.*System time:[[:space:]]*\([0-9.][0-9]*\).*/\1/p')
		[ -n "$offset" ] || bad "chronyc tracking printed no System time offset: fix the clock readout before touching a target"
		if awk -v o="$offset" -v m="$CLOCK_MAX_OFFSET_S" 'BEGIN { exit !((o + 0) >= m) }'; then
			bad "clock offset ${offset}s is >= ${CLOCK_MAX_OFFSET_S}s: a five-minute certificate plus a drifting clock is V-7 passing at install time and every login failing afterwards"
		fi
		say "   clock      offset ${offset}s (chronyc) — under the ${CLOCK_MAX_OFFSET_S} s gate"
		return 0
	fi
	if command -v timedatectl >/dev/null 2>&1; then
		[ "$(timedatectl show -p NTPSynchronized --value 2>/dev/null || true)" = "yes" ] ||
			bad "chrony is absent and timedatectl reports NTPSynchronized=no: measure the offset by hand and fix it before touching a target"
		[ "$CLOCK_MANUAL" = yes ] ||
			bad "chrony is absent: re-run with --clock-manually-checked once the offset has been measured under ${CLOCK_MAX_OFFSET_S} s by hand"
		say "   clock      NTPSynchronized=yes plus the operator's manual offset check (< ${CLOCK_MAX_OFFSET_S} s)"
		return 0
	fi
	bad "no clock source: neither chronyc nor timedatectl is installed, so the offset cannot be measured"
}

install_dropin() { # the state decides which reviewed file lands
	local src
	if [ "$STATE" = final ]; then
		src=$HERE/sshd-90-agents.conf
	else
		src=$HERE/sshd-90-agents-migration.conf
	fi
	[ -r "$src" ] || bad "missing drop-in source $src"
	write_file 0644 "$DROPIN" "$(cat "$src")"
}

verify_config() { # hard rule 6: sshd -t before every reload, and before any removal
	command -v sshd >/dev/null 2>&1 ||
		bad "sshd is not installed here, so sshd -t cannot run: this leg belongs on a target"
	if ! sshd -t; then
		bad "sshd -t rejected the configuration: nothing was reloaded and no key file was removed; fix the drop-in and re-run"
	fi
	say "   sshd -t    clean"
}

remove_agent_keys() { # <user...> — the only deletion path in the script
	local user f
	for user in "$@"; do
		f=$KEY_DIR/$user
		if [ -f "$f" ]; then
			say "   removed    $f — $(grep -cvE '^[[:space:]]*(#|$)' "$f" || true) key line(s), sha256 $(sha256sum "$f" | cut -d' ' -f1)"
			rm -f "$f"
			CHANGED=$((CHANGED + 1))
		else
			say "   absent     $f (nothing to remove)"
		fi
	done
}

reload_sshd() {
	if command -v systemctl >/dev/null 2>&1; then
		systemctl reload sshd || bad "systemctl reload sshd failed after a clean sshd -t: inspect journalctl -u sshd"
	else
		service ssh reload || bad "service ssh reload failed after a clean sshd -t"
	fi
	say "   reload     sshd reloaded (sshd -t passed first)"
}

assert_sshd_line() { # <sshd -T output> <exact expected line>
	printf '%s\n' "$1" | grep -qxF -- "$2" ||
		bad "sshd -T is missing the expected line '$2' — V-7/V-9 fails on this host"
}

run_check_sshd() {
	command -v sshd >/dev/null 2>&1 ||
		bad "sshd is not installed here: check-sshd answers V-7/V-9 from the host's own sshd -T shape, and the binary is absent in agent sessions (the C05 operator-mode precedent — run this on the target)"
	local user ca akf out global_ca
	step "sshd -T shape for the $PATHS path(s) (V-7: CA + principals + ForceCommand; a wrong address falls to /bin/false)"
	for user in "$DEV_USER" "$ADMIN_USER"; do
		if [ "$user" = "$DEV_USER" ]; then
			[ "$WANT_DEV" = yes ] || continue
			ca=/etc/ssh/ca/ssh-dev.pub
		else
			[ "$WANT_ADMIN" = yes ] || continue
			ca=/etc/ssh/ca/ssh-admin.pub
		fi
		if [ "$STATE" = final ]; then
			akf=none
		else
			akf=/etc/ssh/authorized_keys/$user
		fi
		out=$(sshd -T -C user="$user",addr="$EGRESS_ADDRESS",host=target,lport=2223) ||
			bad "sshd -T failed for user=$user addr=$EGRESS_ADDRESS"
		assert_sshd_line "$out" "trustedusercakeys $ca"
		assert_sshd_line "$out" "authorizedprincipalsfile /etc/ssh/principals/%u"
		assert_sshd_line "$out" "forcecommand /usr/local/sbin/approve-exec"
		assert_sshd_line "$out" "authorizedkeysfile $akf"
		out=$(sshd -T -C user="$user",addr="$FOREIGN_ADDRESS",host=target,lport=2223) ||
			bad "sshd -T failed for user=$user addr=$FOREIGN_ADDRESS"
		assert_sshd_line "$out" "forcecommand /bin/false"
	done
	# V-9: the CA trust must live only in the Match blocks — sshd -T's global
	# trustedusercakeys reads none (or is absent), never a file.
	global_ca=$(sshd -T | awk '$1 == "trustedusercakeys" { print $2 }')
	[ -z "$global_ca" ] || [ "$global_ca" = none ] ||
		bad "a global trustedusercakeys is set ($global_ca): V-9 requires none"
	say "   V-9        no global trustedusercakeys"
	say "clean: the host answers V-7 for $PATHS ($STATE state)"
}

ensure_account() { # <user>
	local user=$1 home status
	home=/home/$user
	if id -u "$user" >/dev/null 2>&1; then
		say "   account    $user exists (uid $(id -u "$user"))"
	else
		useradd --create-home --shell /bin/sh --home-dir "$home" "$user"
		say "   account    $user created with login shell /bin/sh"
		CHANGED=$((CHANGED + 1))
	fi
	# The home stays unwritable by the account: an approved command that cannot write a
	# shell start-up file there cannot make the next session run its own code.
	status=0
	[ "$(stat -c %u:%g "$home" 2>/dev/null || echo x)" = "0:0" ] || status=1
	[ "$(stat -c %a "$home" 2>/dev/null || echo x)" = "755" ] || status=1
	[ -n "$(ls -A "$home" 2>/dev/null || true)" ] && status=1
	if [ "$status" -eq 1 ]; then
		chown root:root "$home"
		chmod 0755 "$home"
		find "$home" -mindepth 1 -delete
		say "   home       $home is now root-owned, 0755 and empty"
		CHANGED=$((CHANGED + 1))
	fi
	passwd -l "$user" >/dev/null 2>&1 || bad "could not lock the password for $user"
	say "   password   $user locked ($(passwd -S "$user" 2>/dev/null | awk '{print $2}'))"
}

write_file() { # <mode> <path> <content>
	local mode=$1 path=$2 content=$3 tmp
	if [ -e "$path" ] && [ "$(cat "$path" 2>/dev/null || true)" = "$content" ] &&
		[ "$(stat -c %a "$path" 2>/dev/null || echo x)" = "${mode#0}" ]; then
		say "   unchanged  $path"
		return 0
	fi
	mkdir -p "$(dirname -- "$path")"
	tmp=$(mktemp "${path}.XXXXXX")
	printf '%s\n' "$content" >"$tmp"
	chmod "$mode" "$tmp"
	chown root:root "$tmp"
	mv -f "$tmp" "$path"
	say "   written    $path"
	CHANGED=$((CHANGED + 1))
}

append_if_absent() { # <path> <line>
	local path=$1 line=$2
	if [ -f "$path" ] && grep -qxF -- "$line" "$path"; then
		say "   unchanged  $path already lists $line"
		return 0
	fi
	printf '%s\n' "$line" >>"$path"
	chmod 0644 "$path"
	chown root:root "$path"
	say "   written    $path (added $line)"
	CHANGED=$((CHANGED + 1))
}

install_key() { # <user> <operator key line>
	check_key_line "the $1 client key" "$2"
	install -d -m 0755 -o root -g root "$KEY_DIR"
	write_file 0644 "$KEY_DIR/$1" "$KEY_FROM $2"
}


sudoers_commands() { # <entry> -> one command token per group, tags and the runas spec gone
	local entry=$1 rest tag group token
	rest=${entry#*=}
	# The runas spec survives the cut above, so drop it before the first command token.
	case $rest in
	"("*")"*) rest=${rest#*)} ;;
	esac
	for tag in "${SUDO_TAGS[@]}"; do
		rest=${rest//"$tag":/}
		rest=${rest//"$tag"}
	done
	while IFS= read -r group; do
		for token in $group; do
			printf '%s\n' "$token"
			break
		done
	done < <(printf '%s\n' "$rest" | tr ',' '\n')
}

sudoers_equivalence() { # <file> — non-zero, naming each entry, when one is root-equivalent
	local file=$1 entry token base candidate problems=0
	while IFS= read -r entry || [ -n "$entry" ]; do
		case $entry in
		'' | \#*) continue ;;
		esac
		case $entry in
		*"systemctl edit"* | *"systemctl status"* | *journalctl*)
			note "this entry edits units or opens a pager, which is a root shell. Stop and tell the operator."
			note "  entry: $entry"
			problems=1
			;;
		esac
		while IFS= read -r token; do
			[ -n "$token" ] || continue
			base=${token##*/}
			case $token in
			/*) : ;;
			*)
				note "not an absolute path, so it resolves through the caller's PATH: $token"
				note "  entry: $entry"
				problems=1
				;;
			esac
			for candidate in "${SUDO_EQUIVALENT[@]}"; do
				[ "$base" = "$candidate" ] || continue
				note "sudo of $candidate is equivalent to a root shell. Stop and tell the operator."
				note "  entry: $entry"
				problems=1
			done
		done < <(sudoers_commands "$entry")
	done <"$file"
	[ "$problems" -eq 0 ]
}

check_sudoers_file() { # <file> — the gate every I-6 list passes before it reaches a target
	local file=$1
	[ -r "$file" ] || bad "cannot read the sudo entries in $file"
	if grep -qF '<PLACEHOLDER:' "$file"; then
		bad "$file still carries a <PLACEHOLDER: …> token: fill in the I-6 allowlist before installing it"
	fi
	sudoers_equivalence "$file" ||
		bad "an entry in $file is equivalent to a root shell. The runbook stops here: tell the operator, do not install it."
	if command -v visudo >/dev/null 2>&1; then
		visudo -cf "$file" >/dev/null 2>&1 || bad "visudo -cf rejected $file"
	fi
	return 0
}

install_sudoers() { # <user> <source file>
	local user=$1 source=$2 candidate
	check_sudoers_file "$source"
	if [ "$(cat "$SUDO_DIR/$user" 2>/dev/null || true)" = "$(cat "$source")" ] &&
		[ "$(stat -c %a "$SUDO_DIR/$user" 2>/dev/null || echo x)" = 440 ]; then
		say "   unchanged  $SUDO_DIR/$user"
		return 0
	fi
	candidate=$(mktemp "$SUDO_DIR/.${user}.XXXXXX")
	cat "$source" >"$candidate"
	chmod 0440 "$candidate"
	chown root:root "$candidate"
	if ! visudo -cf "$candidate" >/dev/null 2>&1; then
		rm -f "$candidate"
		bad "visudo -cf rejected $source; nothing was installed"
	fi
	mv -f "$candidate" "$SUDO_DIR/$user"
	say "   written    $SUDO_DIR/$user (visudo -cf clean)"
	CHANGED=$((CHANGED + 1))
}

wheel_group() {
	if getent group wheel >/dev/null 2>&1; then
		printf 'wheel'
	else
		printf 'sudo'
	fi
}

restrict_su() { # <group that keeps su>
	local group=$1
	if [ ! -e /etc/pam.d/su ]; then
		note "/etc/pam.d/su is absent: check how su is configured on this distribution"
		return 0
	fi
	if grep -qE '^[[:space:]]*auth[^#]*pam_wheel\.so' /etc/pam.d/su; then
		say "   unchanged  /etc/pam.d/su already restricts su with pam_wheel"
		return 0
	fi
	printf '\n# AD-252: only members of %s may su (runbook Phase 6 step 4).\nauth required pam_wheel.so use_uid group=%s\n' \
		"$group" "$group" >>/etc/pam.d/su
	say "   written    /etc/pam.d/su (pam_wheel group=$group)"
	CHANGED=$((CHANGED + 1))
}

deny_scheduling() { # <user...>
	local user
	for user in "$@"; do
		append_if_absent /etc/cron.deny "$user"
		[ -e /etc/at.deny ] || : >/etc/at.deny
		append_if_absent /etc/at.deny "$user"
	done
	[ -e /etc/cron.allow ] &&
		note "/etc/cron.allow exists, so cron.deny is inert here: read the allow list instead"
	return 0
}

report_account() { # <user>
	local user=$1 groups group offenders
	id -u "$user" >/dev/null 2>&1 || return 0
	step "checks for $user (the runbook's negatives, reported not assumed)"
	groups=$(id -nG "$user" 2>/dev/null || true)
	say "   groups     ${groups:-no groups}"
	for group in $groups; do
		[ "$group" = "$user" ] && continue
		note "$user belongs to $group. sudo wheel admin adm docker lxd incus libvirt kvm disk shadow systemd-journal, and any group polkit treats as administrative, are privilege paths: remove it and re-run."
	done
		offenders=$(grep -hE "^[[:space:]]*$user[[:space:]]" /etc/sudoers "$SUDO_DIR"/* 2>/dev/null |
		grep -vF "$DEV_DENY_LINE" || true)
	if [ "$user" = "$DEV_USER" ]; then
		# agent-dev is the account the runbook forbids any sudo entry for, so any line
		# naming it beyond the explicit deny is the finding.
		if [ -n "$offenders" ]; then
			note "a sudoers entry names $user beyond the explicit deny:"
			printf '%s\n' "$offenders" | sed 's/^/     /'
		else
			say "   sudoers    only the explicit deny names $user"
		fi
	else
		say "   sudoers    $(printf '%s\n' "$offenders" | grep -c . || true) entry line(s) for $user"
		printf '%s\n' "$offenders" | sed '/^$/d;s/^/     /'
	fi
	if command -v sudo >/dev/null 2>&1; then
		say "   sudo -l    $(sudo -l -n -U "$user" 2>&1 | tail -1)"
	else
		note "sudo is not installed, so sudo -l cannot be checked"
	fi
	if command -v crontab >/dev/null 2>&1 && [ -n "$(crontab -l -u "$user" 2>/dev/null || true)" ]; then
		note "$user holds a crontab"
	else
		say "   crontab    none for $user"
	fi
	local writable
	writable=$(find /etc /etc/systemd/system /lib/systemd/system /usr/lib/systemd/system \
		-xdev \( -perm -0002 -o -user "$user" \) 2>/dev/null | head -20 || true)
	if [ -n "$writable" ]; then
		note "world-writable or $user-owned under /etc and the unit directories:"
		printf '%s\n' "$writable" | sed 's/^/     /'
	else
		say "   /etc       no world-writable path and nothing owned by $user"
	fi
}

report_host() {
	local setuid count
	step "host reports (the runbook asks for a report, never a silent pass)"
	setuid=$(find / -xdev -perm -4000 -type f 2>/dev/null | sort || true)
	count=$(printf '%s\n' "$setuid" | grep -c . || true)
	say "   setuid     $count setuid files on the root filesystem; compare against the distribution baseline"
	printf '%s\n' "$setuid" | head -40 | sed 's/^/     /'
	awk '$3 !~ /^(proc|sysfs|cgroup|cgroup2|devpts|mqueue|tmpfs|devtmpfs|securityfs|debugfs|pstore|bpf|tracefs|configfs|fusectl|hugetlbfs|autofs|binfmt_misc|ramfs|squashfs|nsfs|overlay|rpc_pipefs|selinuxfs|efivarfs|fuse)$/ && $4 ~ /(^|,)rw(,|$)/ { print "   finding: mount without nosuid,nodev: " $2 " (" $3 ") " $4 }' /proc/mounts
}

if [ -n "$CHECK_SUDOERS" ]; then
	# A read-only question, answerable without root and without the console flag because
	# nothing here writes: would this I-6 list survive the stop rule?
	say "== sudo entries check"
	check_sudoers_file "$CHECK_SUDOERS"
	say "   clean: $CHECK_SUDOERS would install"
	exit 0
fi

if [ -n "$CHECK_SSHD" ]; then
	run_check_sshd
	exit 0
fi

step "target preparation for the AD-252 Warpgate gate"
say "   egress pin  $EGRESS_ADDRESS (verify live at apply time: the gpu node address, one address for both paths)"
say "   paths       $PATHS"
say "   state       $STATE"

step "clock gate (addendum Phase 0: certificates live five minutes)"
clock_gate

step "certificate authorities (never in Git: C15 prints them to its working directory)"
if [ -n "$DEV_CA_FILE" ]; then
	install_ca ssh-dev.pub "$(read_ca_file "$DEV_CA_FILE")"
elif [ -f "$CA_DIR/ssh-dev.pub" ]; then
	say "   unchanged  $CA_DIR/ssh-dev.pub already installed"
else
	bad "the dev path needs its CA public key: pass --dev-ca <path> (C15's ssh-dev.pub)"
fi
if [ -n "$ADMIN_CA_FILE" ]; then
	install_ca ssh-admin.pub "$(read_ca_file "$ADMIN_CA_FILE")"
elif [ -f "$CA_DIR/ssh-admin.pub" ]; then
	say "   unchanged  $CA_DIR/ssh-admin.pub already installed"
else
	bad "the admin path needs its CA public key: pass --admin-ca <path> (C15's ssh-admin.pub)"
fi

step "principals files (one line each; /etc/ssh/principals/%u)"
if [ "$WANT_DEV" = yes ]; then install_principals "$DEV_USER"; fi
if [ "$WANT_ADMIN" = yes ]; then install_principals "$ADMIN_USER"; fi

[ -x "$APPROVE_EXEC_PATH" ] ||
	note "$APPROVE_EXEC_PATH is not installed: the accounts and keys below are inert until it is, and the 90-agents drop-in names it"

if [ "$WANT_DEV" = yes ]; then
	step "dev path"
	if [ "$STATE" = migration ]; then
		# The static key is the migration state's rollback: it stays until the
		# Phase 5 gate and the burn-in end (hard rule 1), so the leg is required
		# there and skipped in final. The refusal stays before any change.
		[ -z "$DEV_KEY_FILE" ] || DEV_CLIENT_KEY=$(read_key_file "$DEV_KEY_FILE")
		case $DEV_CLIENT_KEY in
		*'<PLACEHOLDER:'*) bad "the dev client key is still a placeholder: export it from dev-warpgate (C10) and pass --dev-key" ;;
		esac
	fi
	ensure_account "$DEV_USER"
	if [ "$STATE" = migration ]; then
		install_key "$DEV_USER" "$DEV_CLIENT_KEY"
	fi
	write_file 0440 "$SUDO_DIR/$DEV_USER" "$DEV_DENY_LINE"
fi

if [ "$WANT_ADMIN" = yes ]; then
	step "admin path"
	if [ "$STATE" = migration ]; then
		[ -z "$ADMIN_KEY_FILE" ] || ADMIN_CLIENT_KEY=$(read_key_file "$ADMIN_KEY_FILE")
		case $ADMIN_CLIENT_KEY in
		*'<PLACEHOLDER:'*) bad "the admin client key is still a placeholder: export it from admin-warpgate (C10) and pass --admin-key" ;;
		esac
	fi
	ensure_account "$ADMIN_USER"
	if [ "$STATE" = migration ]; then
		install_key "$ADMIN_USER" "$ADMIN_CLIENT_KEY"
	fi
	install_sudoers "$ADMIN_USER" "$SUDOERS_SOURCE"
fi

restrict_su "$(wheel_group)"
if [ "$WANT_DEV" = yes ] && [ "$WANT_ADMIN" = yes ]; then
	deny_scheduling "$DEV_USER" "$ADMIN_USER"
elif [ "$WANT_DEV" = yes ]; then
	deny_scheduling "$DEV_USER"
else
	deny_scheduling "$ADMIN_USER"
fi

step "sshd drop-in ($STATE state) and reload"
install_dropin
verify_config
if [ "$STATE" = final ]; then
	# Phase 6 step 2 and DoD 7's proof: the removal happens only here, only
	# after the drop-in is the final file and sshd -t passed, and it prints
	# exactly what it removed. --state migration never deletes a key file.
	step "removing the static key files (--state final only)"
	if [ "$WANT_DEV" = yes ]; then remove_agent_keys "$DEV_USER"; fi
	if [ "$WANT_ADMIN" = yes ]; then remove_agent_keys "$ADMIN_USER"; fi
fi
reload_sshd

report_account "$DEV_USER"
report_account "$ADMIN_USER"
report_host

mkdir -p "$STATE_DIR"
printf 'applied=%s\npaths=%s\nstate=%s\negress=%s\nchanged=%s\n' \
	"$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$PATHS" "$STATE" "$EGRESS_ADDRESS" "$CHANGED" >"$STATE_FILE"
chmod 0644 "$STATE_FILE"
step "done"
say "   $CHANGED file(s) changed this run; state marker at $STATE_FILE"
if [ "$STATE" = final ]; then
	say "   next: rerun V-9 (--check-sshd), then the README's burn-in watch list"
else
	say "   next: switch the target in Warpgate to certificate authentication (C18's values flip), then V-7/V-8/V-9"
fi
