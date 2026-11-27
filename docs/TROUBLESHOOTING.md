# NixOS Flake Troubleshooting Guide

This guide helps you debug and fix common issues when working with your NixOS flake configuration.

## Table of Contents

1. [Debugging Tools](#debugging-tools)
2. [Common Errors and Solutions](#common-errors-and-solutions)
3. [Safe Testing Practices](#safe-testing-practices)
4. [Reading Error Messages](#reading-error-messages)
5. [Validation Commands](#validation-commands)
6. [Recovery Procedures](#recovery-procedures)

---

## Debugging Tools

### Essential Commands for Troubleshooting

#### 1. Check Flake Validity
```bash
nix flake check
```
**What it does:** Validates your flake structure and checks for basic errors  
**When to use:** Before committing changes, after modifying flake.nix  
**What to look for:** Evaluation errors, missing outputs, syntax errors

#### 2. Show Flake Outputs
```bash
nix flake show
```
**What it does:** Lists all outputs defined in your flake  
**When to use:** To verify your hosts are correctly defined  
**Expected output:**
```
git+file:///home/sithy/Development/nix-dev/nix-config
├───nixosConfigurations
│   ├───sithy-one: NixOS configuration
│   └───sithy-top: NixOS configuration
```

#### 3. Inspect Option Values
```bash
# Check a specific option's value
nixos-option services.pipewire.enable

# Check a custom option
nixos-option mySystem.laptop.enable

# See option definition and value
nixos-option --xml services.xserver.enable
```
**What it does:** Shows current value and definition of any option  
**When to use:** To verify options are set correctly, debug conditionals

#### 4. Evaluate Configuration
```bash
# Evaluate your config without building
nix eval .#nixosConfigurations.sithy-one.config.networking.hostName

# Check if a module is enabled
nix eval .#nixosConfigurations.sithy-one.config.services.pipewire.enable
```
**What it does:** Evaluates expressions without building the whole system  
**When to use:** Quick checks without waiting for full build

#### 5. Test Build Without Switching
```bash
# Build but don't activate
nixos-rebuild build --flake .#sithy-one

# Test (temporary activation until reboot)
nixos-rebuild test --flake .#sithy-one

# Dry run (show what would change)
nixos-rebuild dry-run --flake .#sithy-one

# Dry activation (show activation steps)
nixos-rebuild dry-activate --flake .#sithy-one
```
**What it does:** Builds and optionally tests without permanent changes  
**When to use:** Testing changes before committing to them

#### 6. Update Flake Inputs
```bash
# Update all inputs
nix flake update

# Update specific input
nix flake lock --update-input nixpkgs

# Show what would be updated
nix flake lock --update-input nixpkgs --dry-run
```
**What it does:** Updates dependencies to latest versions  
**When to use:** Regular maintenance, when packages are outdated

#### 7. View Flake Metadata
```bash
nix flake metadata
```
**What it does:** Shows flake inputs, last modified, etc.  
**When to use:** Verify input versions, check flake.lock status

#### 8. Trace Evaluation
```bash
# Show detailed evaluation trace
nixos-rebuild build --flake .#sithy-one --show-trace

# Maximum verbosity
nixos-rebuild build --flake .#sithy-one --show-trace --verbose
```
**What it does:** Shows complete evaluation stack trace  
**When to use:** Debugging complex evaluation errors

---

## Common Errors and Solutions

### Error 1: "attribute 'X' missing"

**Example:**
```
error: attribute 'sithy-one' missing
```

**Cause:** The requested host doesn't exist in `nixosConfigurations`

**Solution:**
1. Check [flake.nix](../flake.nix) lines 28-32
2. Verify the host name is defined:
   ```nix
   nixosConfigurations = {
     sithy-one = mkHost { hostname = "sithy-one"; };  # ← Must match
   };
   ```
3. Ensure you're using the correct name: `--flake .#sithy-one`

**Quick fix:**
```bash
# List all available hosts
nix flake show | grep nixosConfigurations
```

---

### Error 2: "infinite recursion encountered"

**Example:**
```
error: infinite recursion encountered
```

**Cause:** Circular dependency in module imports or option references

**Common scenarios:**
- Module A imports Module B, Module B imports Module A
- Option references itself: `config.foo = config.foo + 1`

**Solution:**
1. Check recent changes to imports
2. Look for circular references in option definitions
3. Use `--show-trace` to see where recursion occurs:
   ```bash
   nixos-rebuild build --flake .#sithy-one --show-trace
   ```

**Prevention:**
- Use `lib.mkDefault` for default values that should be overridable
- Avoid option definitions that reference themselves

---

### Error 3: "The option 'X' is used but not defined"

**Example:**
```
error: The option 'mySystem.laptop.enable' is used but not defined
```

**Cause:** Using an option that hasn't been defined in any module

**Solution:**
1. Check if [modules/systemConfig/host-options.nix](../modules/systemConfig/host-options.nix) is imported
2. Verify the option is defined (lines 7-27)
3. Ensure [modules/default.nix](../modules/default.nix) imports host-options.nix (line 5)

**Quick check:**
```bash
# See if option exists
nixos-option mySystem.laptop.enable
```

---

### Error 4: "The option 'X' has conflicting definitions"

**Example:**
```
error: The option 'networking.hostName' has conflicting definitions:
  - In '/path/to/configuration.nix': "laptop"
  - In '/path/to/host.nix': "desktop"
```

**Cause:** Multiple modules setting the same single-value option to different values

**Solution:**
1. Identify which modules are setting the option (error shows paths)
2. Choose which value should win
3. Remove or comment out the other definition
4. Or use `lib.mkForce` to override:
   ```nix
   networking.hostName = lib.mkForce "correct-name";
   ```

**Priority system:**
- Default: `lib.mkDefault value` (lowest priority, easily overridden)
- Normal: `option = value` (normal priority)
- Force: `lib.mkForce value` (highest priority, overrides others)

---

### Error 5: "file 'X' was not found"

**Example:**
```
error: file 'modules/foo.nix' was not found in the Nix search path
```

**Cause:** Import path is incorrect or file doesn't exist

**Solution:**
1. Check if the file exists:
   ```bash
   ls -la modules/foo.nix
   ```
2. Verify import path is correct relative to the importing file
3. Check for typos in filename or path

**Path rules:**
- `./` means relative to current file
- `../` means parent directory
- Paths are always relative, never absolute (except special cases)

---

### Error 6: "Package 'X' is unfree"

**Example:**
```
error: Package 'discord-0.0.24' has an unfree license, refusing to evaluate
```

**Cause:** Trying to use proprietary software without allowing unfree packages

**Solution:**

**System-level:** Add to [configuration.nix](../configuration.nix):
```nix
nixpkgs.config.allowUnfree = true;
```

**User-level:** Already set in [users/sithy/home.nix](../users/sithy/home.nix) line 19:
```nix
nixpkgs.config.allowUnfree = true;
```

**Per-package:** Allow specific packages only:
```nix
nixpkgs.config.allowUnfreePredicate = pkg: builtins.elem (lib.getName pkg) [
  "discord"
  "steam"
];
```

---

### Error 7: "builder for 'X' failed"

**Example:**
```
error: builder for '/nix/store/...-package-1.0.drv' failed with exit code 2
```

**Cause:** Package build failed (compilation error, missing dependencies, etc.)

**Solution:**
1. Check if it's a known issue:
   ```bash
   # Search NixOS issues
   # https://github.com/NixOS/nixpkgs/issues
   ```
2. Try using unstable version:
   ```nix
   environment.systemPackages = [ pkgs-unstable.package-name ];
   ```
3. Check build logs:
   ```bash
   nix log /nix/store/...-package-1.0.drv
   ```
4. Try rebuilding without cache:
   ```bash
   nixos-rebuild build --flake .#sithy-one --option substitute false
   ```

---

### Error 8: "syntax error, unexpected X"

**Example:**
```
error: syntax error, unexpected '}', expecting ';'
       at /path/to/file.nix:42:5
```

**Cause:** Nix syntax error (missing semicolon, unbalanced braces, etc.)

**Common mistakes:**
- Forgetting semicolons after attribute definitions
- Mismatched `{ }`, `[ ]`, or `( )`
- Using `=` instead of `=` in `let` bindings

**Solution:**
1. Check line number mentioned in error
2. Look for common syntax issues:
   ```nix
   # WRONG:
   option = value   # Missing semicolon
   option = value;  # CORRECT
   
   # WRONG:
   { foo = bar      # Missing closing brace
   
   # CORRECT:
   { foo = bar; }
   ```
3. Use syntax highlighting in your editor (helps catch these)

---

### Error 9: "cached failure of attribute X"

**Example:**
```
error: cached failure of attribute 'steam'
```

**Cause:** Previous build failed and result was cached

**Solution:**
```bash
# Clear the evaluation cache
rm -rf ~/.cache/nix

# Or force re-evaluation
nixos-rebuild build --flake .#sithy-one --option eval-cache false
```

---

### Error 10: "collision between X and Y"

**Example:**
```
error: collision between '/nix/store/...-foo-1.0/bin/bar' and '/nix/store/...-baz-1.0/bin/bar'
```

**Cause:** Two packages trying to install the same file

**Solution:**
1. Check if you're installing conflicting packages:
   ```bash
   # List all packages
   nix-env -qa | grep package-name
   ```
2. Choose one package or use `buildEnv` to resolve:
   ```nix
   environment.systemPackages = [
     (pkgs.buildEnv {
       name = "my-env";
       paths = [ pkgs.foo pkgs.baz ];
       pathsToLink = [ "/bin" ];
       ignoreCollisions = true;  # Last one wins
     })
   ];
   ```

---

## Safe Testing Practices

### The Safe Testing Workflow

1. **Make changes in a branch:**
   ```bash
   git checkout -b test-new-feature
   ```

2. **Validate the flake:**
   ```bash
   nix flake check
   ```

3. **Build without switching:**
   ```bash
   nixos-rebuild build --flake .#sithy-one
   ```

4. **Test temporarily:**
   ```bash
   sudo nixos-rebuild test --flake .#sithy-one
   ```
   ⚠️ This activates until reboot - if something breaks, just reboot!

5. **If test succeeds, switch permanently:**
   ```bash
   sudo nixos-rebuild switch --flake .#sithy-one
   ```

6. **Commit if everything works:**
   ```bash
   git add .
   git commit -m "Add new feature"
   git checkout master
   git merge test-new-feature
   ```

### Testing User Changes Only

```bash
# Rebuild just Home Manager (faster, system-level untouched)
home-manager switch --flake .#sithy

# Or if home-manager is integrated (your setup):
nixos-rebuild build --flake .#sithy-one  # Builds everything
# Then just activate user changes manually
```

### Quick Test: Virtual Machine

```bash
# Build a VM to test your config
nixos-rebuild build-vm --flake .#sithy-one

# Run the VM
./result/bin/run-sithy-one-vm

# Test inside VM, close when done (no persistence)
```

---

## Reading Error Messages

### Anatomy of a NixOS Error

```
error: The option 'services.foo' has conflicting definitions:
       ^^^^^^ Error type
       
  - In '/nix/store/.../configuration.nix': true
    ^^^^^^^^^^^^^^^^^^ Source of conflict #1
    
  - In '/nix/store/.../modules/bar.nix': false
    ^^^^^^^^^^^^^^^^^^ Source of conflict #2
    
Use 'lib.mkForce value' to override.
^^^^^^^^^^^^^^^^^ Suggested solution
```

**How to read it:**
1. **Error type:** What kind of problem (conflicting definition, missing option, etc.)
2. **Option name:** Which configuration option is affected
3. **Sources:** Which files are involved
4. **Suggestion:** How to fix it (if available)

### Using --show-trace Effectively

```bash
nixos-rebuild build --flake .#sithy-one --show-trace
```

**Trace output format:**
```
… while evaluating the attribute 'config.system.build.toplevel'
  at /nix/store/.../nixos/modules/system/activation/top-level.nix:27:5
  
… while evaluating the option 'environment.systemPackages'
  at /nix/store/.../nixos/modules/config/system-environment.nix:28:5
  
error: undefined variable 'pkgg'
       Did you mean 'pkgs'?
```

**How to use the trace:**
1. Read from bottom to top (most recent first)
2. Find the first file that's in YOUR config (not /nix/store/)
3. Go to that file and line number
4. Look for the issue mentioned in the error

---

## Validation Commands

### Pre-Commit Checklist

Run these before committing configuration changes:

```bash
# 1. Validate flake structure
nix flake check

# 2. Format nix files (optional but recommended)
nixfmt *.nix

# 3. Build configuration
nixos-rebuild build --flake .#sithy-one

# 4. Check for evaluation warnings
nixos-rebuild build --flake .#sithy-one 2>&1 | grep -i warn

# 5. Verify critical options
nixos-option networking.hostName
nixos-option system.stateVersion

# 6. Test if flake.lock is valid
git add flake.lock
nix flake metadata
```

### Regular Maintenance Commands

```bash
# Update flake inputs (monthly)
nix flake update

# Garbage collect old generations (weekly)
sudo nix-collect-garbage --delete-older-than 7d

# Optimize Nix store (monthly)
sudo nix-store --optimise

# List generations
sudo nix-env --list-generations --profile /nix/var/nix/profiles/system

# Check store health
nix-store --verify --check-contents
```

---

## Recovery Procedures

### System Won't Boot After nixos-rebuild

**Symptom:** GRUB shows generations, but system won't start

**Solution:**
1. **At GRUB menu:** Select previous generation (should be listed)
2. **Boot into previous generation**
3. **Fix the issue:**
   ```bash
   cd /home/sithy/Development/nix-dev/nix-config
   git log  # See what changed
   git revert HEAD  # Undo last commit
   ```
4. **Rebuild:**
   ```bash
   sudo nixos-rebuild switch --flake .#sithy-one
   ```

### Rollback to Previous Generation

```bash
# List generations
sudo nix-env --list-generations --profile /nix/var/nix/profiles/system

# Rollback to previous
sudo nixos-rebuild switch --rollback

# Rollback to specific generation
sudo nix-env --switch-generation 42 --profile /nix/var/nix/profiles/system
sudo /nix/var/nix/profiles/system/bin/switch-to-configuration switch
```

### Delete Problematic Generation

```bash
# List generations with numbers
sudo nix-env --list-generations --profile /nix/var/nix/profiles/system

# Delete specific generation
sudo nix-env --delete-generations 42 --profile /nix/var/nix/profiles/system

# Delete all except current
sudo nix-env --delete-generations old --profile /nix/var/nix/profiles/system
```

### Rescue from Broken Configuration

If you can't boot at all:

1. **Boot from NixOS installation media**
2. **Mount your system:**
   ```bash
   mount /dev/sdXY /mnt
   mount /dev/sdXZ /mnt/boot  # If separate boot partition
   ```
3. **Enter chroot:**
   ```bash
   nixos-enter --root /mnt
   ```
4. **Rollback or fix:**
   ```bash
   # Rollback
   nix-env --switch-generation <previous-number> --profile /nix/var/nix/profiles/system
   
   # Or edit config
   cd /home/sithy/Development/nix-dev/nix-config
   # Fix the issue
   nixos-rebuild switch --flake .#sithy-one
   ```
5. **Exit and reboot:**
   ```bash
   exit
   reboot
   ```

### Home Manager Issues

```bash
# Rollback Home Manager
home-manager generations
home-manager switch --rollback

# Remove Home Manager state and rebuild
rm -rf ~/.local/state/home-manager
home-manager switch --flake .#sithy
```

---

## Tips for Effective Debugging

### 1. Start Simple
- Comment out recent changes
- Build with minimal config
- Add back changes incrementally

### 2. Use Version Control
```bash
# See what changed
git diff

# Bisect to find problematic commit
git bisect start
git bisect bad  # Current (broken) commit
git bisect good <last-working-commit>
# Git will help you find the breaking commit
```

### 3. Check Logs
```bash
# System logs
journalctl -xe

# Service-specific logs
journalctl -u servicename

# Boot logs
journalctl -b
```

### 4. Verify Assumptions
```bash
# Check if module is actually imported
nix eval .#nixosConfigurations.sithy-one.config.imports

# Check if option has expected value
nixos-option mySystem.laptop.enable
```

### 5. Search for Similar Issues
- [NixOS Discourse](https://discourse.nixos.org/)
- [NixOS GitHub Issues](https://github.com/NixOS/nixpkgs/issues)
- [r/NixOS](https://www.reddit.com/r/NixOS/)

---

## Quick Reference: Error → Command

| Problem | Command |
|---------|---------|
| Syntax error | `nixos-rebuild build --show-trace` |
| Module not found | `ls -la path/to/module.nix` |
| Option undefined | `nixos-option option.name` |
| Flake invalid | `nix flake check` |
| Build fails | `nix log /nix/store/...drv` |
| Cache issues | `rm -rf ~/.cache/nix` |
| Test changes | `nixos-rebuild test` |
| Rollback | `nixos-rebuild switch --rollback` |
| Update inputs | `nix flake update` |
| List hosts | `nix flake show` |

---

## Getting Help

When asking for help, include:

1. **Full error message:**
   ```bash
   nixos-rebuild build --flake .#sithy-one --show-trace 2>&1 | tee error.log
   ```

2. **Recent changes:**
   ```bash
   git log -5 --oneline
   git diff HEAD~1
   ```

3. **NixOS version:**
   ```bash
   nixos-version
   ```

4. **Flake metadata:**
   ```bash
   nix flake metadata
   ```

5. **Relevant configuration snippets** (the module causing issues)

---

**Remember:** NixOS is declarative and atomic - if something breaks, you can always rollback to a working state!
