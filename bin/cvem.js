#!/usr/bin/env node

const path = require('path');
const scriptPath = path.join(__dirname, '..', 'scripts', 'cvem.sh');

console.log(`\x1b[31mThis script must be sourced to work properly.\x1b[0m`);
console.log(`\nPlease run:\n`);
console.log(`  \x1b[33msource ${scriptPath}\x1b[0m`);
console.log(`\nOr add a shell function to your ~/.bashrc or ~/.zshrc:\n`);
console.log(`  \x1b[33mcvem() { source "${scriptPath}"; }\x1b[0m`);
console.log(`\nTip: Run \x1b[33mcvem-setup\x1b[0m to auto-configure shell functions.\n`);
