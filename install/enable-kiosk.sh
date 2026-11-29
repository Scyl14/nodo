#!/bin/bash
# Kept so an old command still works. The installer itself does this.
exec "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/install.sh" --update
