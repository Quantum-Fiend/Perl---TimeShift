# PERL-TIMESHIFT Architecture Guide

This document details the internal design of the forensic engine, storage model, and state transition lifecycle.

---

## 🏗️ High-Level Component Mesh

```mermaid
graph LR
    subgraph Engine
        R["Recorder"]
        P["Replayer"]
        C["Comparator"]
    end
    
    subgraph Virtualization
        S["Sandbox"]
        D["Determinist"]
    end
    
    subgraph storage ["Forensic Store"]
        SA["Snapshots (.json.gz)"]
        BL["Blobs (.gz)"]
    end
    
    R --> S
    R --> FS["Filesystem Logic"]
    FS --> storage
    
    P --> S
    P --> storage
    
    C --> SA
```

---

## 🧬 Forensic Lifecycle

The engine follows a strict **"Copy-on-Capture"** model to ensure bit-perfect integrity.

```mermaid
sequenceDiagram
    participant U as User
    participant E as Recorder Engine
    participant S as Sandbox Context
    participant F as Forensic Store

    U->>E: run "cmd"
    E->>S: create_env(sbx_id)
    Note over S: Set PERL_HASH_SEED & SOURCE_DATE_EPOCH
    E->>F: snapshot_before()
    E->>S: system("cmd")
    S->>E: capture_io()
    E->>F: snapshot_after()
    E->>F: sign_snapshot(hmac_256)
    E->>U: Snapshot ID
```

---

## 🧊 Data Integrity & Storage

### 1. Content-Addressable Blobs
Files are stored as deduplicated blobs. The filename in storage is the **SHA-256** hash of its content.
- Enabled by `PerlTimeShift::Filesystem`.
- Compressed transparently via `IO::Compress::Gzip`.

### 2. Canonical Serialization
To ensure `verify` works across different Perl versions or JSON implementations:
- Recursive deep-stringification of all data structures.
- Lexicographical key sorting (canonical JSON).
- UTF-8 binary encoding before hashing.

### 3. Garbage Collection
The `PerlTimeShift::GC` module implements a **Mark-and-Sweep** algorithm:
1. **Mark**: Scan all `snapshots/*.json.gz` to find referenced hashes.
2. **Sweep**: Delete any blob in `blobs/` not present in the reference map.

---

## 🛡️ Forensic Security

PERL-TIMESHIFT uses an **HMAC-SHA256** signature scheme. The secret key is loaded from `.ptimeshiftrc` or the `PTIMESHIFT_SECRET` environment variable. This ensures that the execution trace and the filesystem deltas are inextricably linked and cannot be modified without detection.
