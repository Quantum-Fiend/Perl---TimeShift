# Setup Guide

## Requirements
- Perl 5.14+ (for JSON::PP and high-res timers)
- No external CPAN modules required!

## Installation
Just copy the `lib/` directory and `bin/ptimeshift` script to your project or include them in your PATH.

## Configuration
The tool creates a `.ptimeshift` directory in your current working directory to store all temporal data. To reset, simply delete this directory.

## Running Tests
Run the included test suite to verify compatibility with your environment:
```bash
perl -Ilib t/01_snapshot.t
perl -Ilib t/02_filesystem.t
```
