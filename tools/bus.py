#!/usr/bin/env python3
"""
CyberpunkBuildManager - Multi-Agent Event Bus & Resource Locking Utility
Provides cross-session messaging, status reporting, and resource locking (e.g. game deployment)
across all agent sessions and git worktrees without external dependencies.
"""

import sys
import os
import json
import time
import argparse
import subprocess

def get_repo_root():
    script_dir = os.path.dirname(os.path.abspath(__file__))
    try:
        p = subprocess.run(['git', '-C', script_dir, 'rev-parse', '--git-common-dir'], capture_output=True, text=True, check=True)
        common_dir = os.path.abspath(os.path.join(script_dir, p.stdout.strip()))
        if os.path.basename(common_dir) == '.git':
            return os.path.dirname(common_dir)
        return os.path.dirname(common_dir)
    except Exception:
        # Fallback to parent of script directory
        return os.path.dirname(script_dir)

def get_bus_dir():
    root = get_repo_root()
    bus_dir = os.path.join(root, '.agents')
    os.makedirs(os.path.join(bus_dir, 'locks'), exist_ok=True)
    os.makedirs(os.path.join(bus_dir, 'inboxes'), exist_ok=True)
    return bus_dir

def cmd_send(args):
    bus_dir = get_bus_dir()
    timestamp = time.strftime('%Y-%m-%dT%H:%M:%S%z')
    
    file_content = None
    if args.file and os.path.exists(args.file):
        try:
            with open(args.file, 'r', encoding='utf-8') as f:
                file_content = f.read()
        except Exception as e:
            file_content = f"[Error reading file {args.file}: {e}]"

    event = {
        "timestamp": timestamp,
        "from": args.sender,
        "to": args.to,
        "topic": args.topic,
        "message": args.message or "",
        "file_path": args.file or "",
        "file_content": file_content
    }

    # Append to global event bus
    bus_file = os.path.join(bus_dir, 'bus.jsonl')
    with open(bus_file, 'a', encoding='utf-8') as f:
        f.write(json.dumps(event) + '\n')

    # Append to recipient's inbox
    recipient_box = os.path.join(bus_dir, 'inboxes', f"{args.to.lower()}.jsonl")
    with open(recipient_box, 'a', encoding='utf-8') as f:
        f.write(json.dumps(event) + '\n')

    print(f"Message sent from '{args.sender}' to '{args.to}' on topic '{args.topic}'.")

def cmd_read(args):
    bus_dir = get_bus_dir()
    inbox_file = os.path.join(bus_dir, 'inboxes', f"{args.agent.lower()}.jsonl")
    
    if not os.path.exists(inbox_file) or os.path.getsize(inbox_file) == 0:
        print(f"Inbox for '{args.agent}' is empty.")
        return

    messages = []
    with open(inbox_file, 'r', encoding='utf-8') as f:
        for line in f:
            if line.strip():
                try:
                    messages.append(json.loads(line))
                except Exception:
                    pass

    print(f"--- INBOX FOR '{args.agent}' ({len(messages)} message{'s' if len(messages) != 1 else ''}) ---")
    for idx, msg in enumerate(messages, 1):
        print(f"\n[{idx}] {msg.get('timestamp')} | From: {msg.get('from')} | Topic: {msg.get('topic')}")
        if msg.get('message'):
            print(f"Message: {msg.get('message')}")
        if msg.get('file_path'):
            print(f"Attached File: {msg.get('file_path')}")
        if msg.get('file_content'):
            print("--- Content Preview ---")
            lines = msg.get('file_content').splitlines()
            preview = lines[:15]
            for l in preview:
                print(f"  {l}")
            if len(lines) > 15:
                print(f"  ... ({len(lines) - 15} more lines)")

    if args.clear:
        with open(inbox_file, 'w', encoding='utf-8') as f:
            f.truncate(0)
        print(f"\n[Inbox for '{args.agent}' cleared.]")

def cmd_lock(args):
    bus_dir = get_bus_dir()
    lock_file = os.path.join(bus_dir, 'locks', f"{args.resource}.lock")
    now = time.time()

    if os.path.exists(lock_file):
        try:
            with open(lock_file, 'r', encoding='utf-8') as f:
                data = json.load(f)
            expires_at = data.get('expires_at', 0)
            if now < expires_at:
                owner = data.get('owner', 'unknown')
                reason = data.get('reason', 'no reason provided')
                remaining = int((expires_at - now) / 60)
                print(f"[LOCK REJECTED] Resource '{args.resource}' is LOCKED by '{owner}'.")
                print(f"Reason: {reason}")
                print(f"Expires in: {remaining} min (at {time.strftime('%H:%M:%S', time.localtime(expires_at))})")
                sys.exit(1)
            else:
                print(f"[LOCK EXPIRED] Overriding expired lock on '{args.resource}' held by '{data.get('owner')}'.")
        except Exception:
            pass

    ttl_seconds = (args.ttl or 30) * 60
    lock_data = {
        "resource": args.resource,
        "owner": args.owner,
        "reason": args.reason or "Task in progress",
        "acquired_at": time.strftime('%Y-%m-%dT%H:%M:%S%z'),
        "expires_at": now + ttl_seconds
    }

    with open(lock_file, 'w', encoding='utf-8') as f:
        json.dump(lock_data, f, indent=2)

    print(f"[LOCK ACQUIRED] '{args.resource}' acquired by '{args.owner}' for {args.ttl or 30} minutes.")

def cmd_unlock(args):
    bus_dir = get_bus_dir()
    lock_file = os.path.join(bus_dir, 'locks', f"{args.resource}.lock")

    if not os.path.exists(lock_file):
        print(f"Resource '{args.resource}' is not locked.")
        return

    try:
        with open(lock_file, 'r', encoding='utf-8') as f:
            data = json.load(f)
        if args.owner and data.get('owner') != args.owner and not args.force:
            print(f"[UNLOCK REJECTED] Lock is owned by '{data.get('owner')}', not '{args.owner}'. Use --force to override.")
            sys.exit(1)
    except Exception:
        pass

    os.remove(lock_file)
    print(f"[LOCK RELEASED] '{args.resource}' is now free.")

def cmd_status(args):
    bus_dir = get_bus_dir()
    print("=================================================================")
    print(" Cyberpunk Build Manager - Agent Event Bus & Resource Status")
    print("=================================================================")
    print(f"Repo Root: {get_repo_root()}")
    print(f"Bus Dir  : {bus_dir}\n")

    # 1. Active Locks
    print("ACTIVE RESOURCE LOCKS:")
    locks_dir = os.path.join(bus_dir, 'locks')
    now = time.time()
    active_locks = 0
    if os.path.exists(locks_dir):
        for f in os.listdir(locks_dir):
            if f.endswith('.lock'):
                path = os.path.join(locks_dir, f)
                try:
                    with open(path, 'r', encoding='utf-8') as lf:
                        d = json.load(lf)
                    exp = d.get('expires_at', 0)
                    status = f"ACTIVE ({int((exp - now)/60)}m left)" if now < exp else "EXPIRED"
                    print(f"  • {d.get('resource')} -> Owner: {d.get('owner')} | Status: {status} | Reason: {d.get('reason')}")
                    active_locks += 1
                except Exception:
                    pass
    if active_locks == 0:
        print("  (None - all resources free)")

    # 2. Inboxes
    print("\nINBOXES:")
    inbox_dir = os.path.join(bus_dir, 'inboxes')
    has_inbox = False
    if os.path.exists(inbox_dir):
        for f in os.listdir(inbox_dir):
            if f.endswith('.jsonl'):
                path = os.path.join(inbox_dir, f)
                agent = os.path.splitext(f)[0]
                with open(path, 'r', encoding='utf-8') as bf:
                    count = sum(1 for line in bf if line.strip())
                print(f"  • {agent}: {count} unread message{'s' if count != 1 else ''}")
                has_inbox = True
    if not has_inbox:
        print("  (No messages)")

    # 3. Recent Events
    print("\nRECENT BUS EVENTS:")
    bus_file = os.path.join(bus_dir, 'bus.jsonl')
    if os.path.exists(bus_file):
        with open(bus_file, 'r', encoding='utf-8') as f:
            lines = [l.strip() for l in f if l.strip()]
        recent = lines[-5:]
        for line in recent:
            try:
                ev = json.loads(line)
                print(f"  [{ev.get('timestamp')}] {ev.get('from')} -> {ev.get('to')} ({ev.get('topic')}): {ev.get('message')}")
            except Exception:
                pass
        if not recent:
            print("  (No events recorded yet)")
    else:
        print("  (No events recorded yet)")
    print("=================================================================")

def main():
    parser = argparse.ArgumentParser(description="Multi-Agent Bus & Resource Lock Utility")
    sub = parser.add_subparsers(dest="cmd", required=True)

    # send
    p_send = sub.add_parser("send", help="Send a message to an agent inbox")
    p_send.add_argument("--from", dest="sender", required=True, help="Sender name (e.g. worker-codes)")
    p_send.add_argument("--to", required=True, help="Recipient name (e.g. coordinator)")
    p_send.add_argument("--topic", required=True, help="Topic/Header (e.g. PR_READY, RFC_SUBMITTED)")
    p_send.add_argument("--message", "-m", help="Message body")
    p_send.add_argument("--file", "-f", help="Path to markdown/text file to attach")

    # read
    p_read = sub.add_parser("read", help="Read messages from an agent inbox")
    p_read.add_argument("--agent", required=True, help="Agent inbox name (e.g. coordinator)")
    p_read.add_argument("--clear", action="store_true", help="Clear messages after reading")

    # lock
    p_lock = sub.add_parser("lock", help="Acquire a resource lock (e.g. game-deploy)")
    p_lock.add_argument("resource", help="Resource name (e.g. game-deploy)")
    p_lock.add_argument("--owner", required=True, help="Owner name (e.g. worker-tests)")
    p_lock.add_argument("--reason", help="Reason for locking")
    p_lock.add_argument("--ttl", type=int, default=30, help="Lock TTL in minutes (default 30)")

    # unlock
    p_unlock = sub.add_parser("unlock", help="Release a resource lock")
    p_unlock.add_argument("resource", help="Resource name")
    p_unlock.add_argument("--owner", help="Owner name releasing lock")
    p_unlock.add_argument("--force", action="store_true", help="Force unlock regardless of owner")

    # status
    sub.add_parser("status", help="Print overall bus and lock status")

    args = parser.parse_args()
    if args.cmd == "send":
        cmd_send(args)
    elif args.cmd == "read":
        cmd_read(args)
    elif args.cmd == "lock":
        cmd_lock(args)
    elif args.cmd == "unlock":
        cmd_unlock(args)
    elif args.cmd == "status":
        cmd_status(args)

if __name__ == "__main__":
    main()
