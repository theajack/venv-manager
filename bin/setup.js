#!/usr/bin/env node

const fs = require('fs');
const path = require('path');
const os = require('os');

const scriptsDir = path.join(__dirname, '..', 'scripts');
const cvemPath = path.join(scriptsDir, 'cvem.sh');
const pvemPath = path.join(scriptsDir, 'pvem.sh');

const shellFunctions = `
# ── conda-manager (cvem & pvem) ──
cvem() { source "${cvemPath}"; }
pvem() { source "${pvemPath}"; }
`;

const marker = '# ── conda-manager (cvem & pvem) ──';

function getShellRcFile() {
    const shell = process.env.SHELL || '';
    if (shell.includes('zsh')) return path.join(os.homedir(), '.zshrc');
    return path.join(os.homedir(), '.bashrc');
}

const rcFile = getShellRcFile();

console.log(`\nSetting up conda-manager shell functions...\n`);
console.log(`  Shell RC file: \x1b[33m${rcFile}\x1b[0m`);

let content = '';
if (fs.existsSync(rcFile)) {
    content = fs.readFileSync(rcFile, 'utf8');
}

if (content.includes(marker)) {
    // Replace existing block
    const regex = new RegExp(`${marker.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')}[\\s\\S]*?pvem\\(\\) \\{[^}]*\\}`, 'm');
    content = content.replace(regex, shellFunctions.trim());
    console.log(`  \x1b[32mUpdated existing configuration.\x1b[0m`);
} else {
    content = content.trimEnd() + '\n' + shellFunctions;
    console.log(`  \x1b[32mAdded shell functions.\x1b[0m`);
}

fs.writeFileSync(rcFile, content, 'utf8');

console.log(`\n  Functions added:`);
console.log(`    \x1b[33mcvem\x1b[0m → Conda environment selector`);
console.log(`    \x1b[33mpvem\x1b[0m → Python venv selector`);
console.log(`\n  Run \x1b[33msource ${rcFile}\x1b[0m or open a new terminal to use them.\n`);
