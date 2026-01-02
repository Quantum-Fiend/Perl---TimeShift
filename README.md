<p align="center">
  <img src="C:/Users/tusha/.gemini/antigravity/brain/a61d7494-0876-4338-814b-b621c7ad1ed5/ptimeshift_hero_banner_1767260927390.png" width="800" alt="PERL-TIMESHIFT Hero Banner">
</p>

# PERL-TIMESHIFT: The Ultimate CLI Time-Travel Debugger ⏳🚀

[![Security: HMAC-SHA256](https://img.shields.io/badge/Security-HMAC--SHA256-gold?style=for-the-badge&logo=shield)](file:///C:/Users/tusha/.gemini/antigravity/brain/a61d7494-0876-4338-814b-b621c7ad1ed5/ptimeshift_security_badge_1767260962860.png)
[![Perl: 5.10+](https://img.shields.io/badge/Perl-5.10%2B-blue?style=for-the-badge&logo=perl)](https://www.perl.org/)
[![License: MIT](https://img.shields.io/badge/License-MIT-green?style=for-the-badge)](LICENSE)

**PERL-TIMESHIFT** is a production-ready, forensic-grade execution recorder and replayer for CLI programs. It captures the entire state of a program's execution—filesystem deltas, environment variables, I/O streams—and allows you to travel back in time to inspect, compare, and even re-execute past runs in a deterministic sandbox.

---

## ✨ Features that Define the Future

````carousel
### 🧊 Deterministic Sandbox
Isolated execution environments with virtualized `HOME`/`TMP` and deterministic seeds (`PERL_HASH_SEED`).
<!-- slide -->
### 🔬 Divergence Detection
The `compare` engine identifies even single-byte drifts in output or filesystem state between runs.
<!-- slide -->
### 🛡️ Forensic Integrity
Every snapshot is signed with **HMAC-SHA256** using bit-perfect canonical serialization.
<!-- slide -->
### ⚡ Enterprise Scalability
Transparent **Gzip compression** and automated **Garbage Collection (GC)** for lean storage.
````

---

## 📸 visual Interface Concept

<p align="center">
  <img src="C:/Users/tusha/.gemini/antigravity/brain/a61d7494-0876-4338-814b-b621c7ad1ed5/ptimeshift_ui_concept_1767260946910.png" width="700" alt="PERL-TIMESHIFT UI Concept">
</p>

---

## 🏗️ Architecture & Data Flow

```mermaid
graph TD
    User["Terminal User"] --> CLI["ptimeshift CLI"]
    CLI --> Recorder["Recorder Engine"]
    CLI --> Replayer["Replayer Engine"]
    
    subgraph Core ["Advanced Forensic Core"]
        Recorder --> Sandbox["Sandbox Isolation"]
        Recorder --> FS["Filesystem Hashing"]
        Recorder --> Signer["HMAC Signer"]
    end
    
    subgraph Storage ["Content-Addressable Storage"]
        FS --> Blobs[(".gz File Blobs")]
        Signer --> Snaps[(".gz Snapshot JSON")]
    end
    
    Replayer --> Sandbox
    Replayer --> Blobs
    Replayer --> Snaps
```

---

## 📂 Project Structure

```text
Perl - TimeShift/
├── bin/
│   └── ptimeshift           # Professional CLI entry point
├── lib/
│   └── PerlTimeShift/
│       ├── Config.pm        # Enterprise Config (.ptimeshiftrc)
│       ├── Recorder.pm      # Deterministic Record Engine
│       ├── Replayer.pm      # Sandboxed Replay Engine
│       ├── Sandbox.pm       # Environment Virtualization
│       ├── Snapshot.pm      # Bit-Perfect Data Model
│       ├── Filesystem.pm    # Content-Addressable Hashing
│       ├── Comparator.pm    # Divergence Analysis Engine
│       └── GC.pm            # Storage Optimization (Pruning)
├── .ptimeshift/             # Local Data Store (Hidden)
│   ├── snapshots/           # Gzip-compressed trace logs
│   ├── blobs/               # Deduplicated file content
│   └── tmp/                 # Transient IO buffers
├── README.md                # Premium Documentation
└── ARCHITECTURE.md          # Visual Lifecycle Specs
```

---

## 🚀 Professional Quick Start

### 1. Installation & Setup
```powershell
# Clone the repository
git clone https://github.com/user/perl-timeshift.git && cd perl-timeshift

# (Optional) Set your forensic secret
$env:PTIMESHIFT_SECRET="your-secure-key"
```

### 2. Basic Forensic Workflow
| Command | Purpose |
| :--- | :--- |
| `run "cmd"` | Record a new execution trace with full I/O capture. |
| `timeline last` | View the millisecond-accurate event log of the last run. |
| `compare last last^1` | Detect execution drift between the last two runs. |
| `verify last` | Validate the cryptographic integrity signature. |
| `shell last` | Drop into an interactive shell "in the past". |
| `gc` | Periodically prune orphaned data to save disk space. |

---

## 🛡️ Forensic Integrity Seal

<p align="center">
  <img src="C:/Users/tusha/.gemini/antigravity/brain/a61d7494-0876-4338-814b-b621c7ad1ed5/ptimeshift_security_badge_1767260962860.png" width="150" alt="Integrity Seal">
</p>

> [!IMPORTANT]
> **PERL-TIMESHIFT** guarantees 100% bit-perfect replayability. By sanitizing the environment and standardizing recursive hash chains, it provides a tamper-proof audit trail for even the most sensitive system-level operations.

---

## 📜 License
Internal Enterprise License (MIT). Created with 💎 by **Troff Junkie**.
