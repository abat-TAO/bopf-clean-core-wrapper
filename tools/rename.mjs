#!/usr/bin/env node
// Renames the objects of this repository before they are imported into an SAP system, for example when
// the project code BFW collides with existing objects there.
//
//   node tools/rename.mjs --code XY [--letter Y] [--from BFW] [--from-letter Z] [--dry-run]
//   node tools/rename.mjs --namespace /ABCD/ [--code XY] [--from BFW] [--from-letter Z] [--dry-run]
//   node tools/rename.mjs --map renames.json [--dry-run]
//
// --code replaces the project code in all names: ZCL_BFW_ → ZCL_XY_, ZBP_BFW_ → ZBP_XY_, ZBFW_ → ZXY_, the message
// class ZBFW → ZXY and the package $ZBFW → $ZXY. --letter changes the customer namespace letter (Z or Y) at the
// same time. --from and --from-letter name the current code and letter, for a repository that was renamed before.
// --namespace puts an own namespace in the place of the letter: ZCL_BFW_ → /ABCD/CL_BFW_, ZBFW → /ABCD/BFW. The
// slashes may be left out, because Git Bash on Windows takes /ABCD/ for a file path. A repository in a namespace
// cannot be renamed again; start from a fresh clone instead.
// --map renames single objects; the file maps old names to new names, e.g. {"ZCL_BFW_FACTORY": "ZCL_BFW_FACTORIES"}.
// A CDS name that the sources write in mixed case gets the spelling of the new name in that file. All entries apply at
// once, in any order: two objects can even swap their names.
//
// The script rewrites file names and contents in src/ (abapGit files), the documentation and the name patterns in
// abaplint.jsonc, keeps aligned lines aligned and checks the SAP name length limits. The IDs of demo records, such
// as BFW-FIXTURE-CUSTOMER-1, are data and stay.

import { isUtf8 } from 'node:buffer';
import { existsSync, readdirSync, readFileSync, renameSync, statSync, writeFileSync } from 'node:fs';
import { basename, dirname, join, relative } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const sourceFolders = ['src', 'docs'];
const lintConfiguration = 'abaplint.jsonc';
const sourceFiles = ['README.md', lintConfiguration];

// Name length limits of SAP objects; transparent tables are checked separately (16 characters)
const lengthLimits = {
  clas: 30, intf: 30, prog: 40, msag: 20, ddls: 30, tabl: 30, ttyp: 30, dtel: 30, doma: 30, devc: 30,
};
const databaseTableLimit = 16;

function parseArguments(argv) {
  const options = { dryRun: false, letter: 'Z', from: 'BFW', 'from-letter': 'Z' };
  for (let index = 0; index < argv.length; index += 1) {
    const argument = argv[index];
    if (argument === '--dry-run') {
      options.dryRun = true;
    } else if (['--code', '--letter', '--namespace', '--from', '--from-letter', '--map'].includes(argument)) {
      options[argument.slice(2)] = argv[index + 1];
      index += 1;
    } else {
      throw new Error(`Unknown argument ${argument}`);
    }
  }
  if (!options.code && !options.map && !('namespace' in options)) {
    throw new Error('Pass --code <new project code>, --namespace <namespace> or --map <file with old and new names>');
  }
  for (const code of [options.code, options.from].filter(Boolean)) {
    if (!/^[A-Z][A-Z0-9]{0,12}$/i.test(code)) {
      throw new Error('A project code consists of letters and digits and starts with a letter');
    }
  }
  for (const letter of [options.letter, options['from-letter']]) {
    if (!/^[ZY]$/i.test(letter)) {
      throw new Error('The namespace letter is Z or Y');
    }
  }
  // What the new names start with
  options.prefix = options.letter.toUpperCase();
  if ('namespace' in options) {
    const { namespace = '' } = options;
    const [, name] = /^\/?([A-Z][A-Z0-9]{2,7})\/?$/i.exec(namespace) ?? [];
    if (!name) {
      throw new Error(`--namespace ${namespace}: a namespace has three to eight letters and digits `
        + 'and starts with a letter, e.g. /ABCD/ or ABCD');
    }
    if (argv.includes('--letter')) {
      throw new Error('Pass either --letter or --namespace');
    }
    options.prefix = `/${name.toUpperCase()}/`;
    options.code ??= options.from;
  }
  return options;
}

// Characters that belong to an ABAP name
const nameCharacter = '[A-Za-z0-9_$]';

// Inside a longer name, an object name starts only after the prefix of a local class (lsc_zbfw_r_demoorder) and after
// an encoded slash in the links of a behavior definition (%2Fzbfw_r_demoorder)
const localClassPrefix = '\\bl[a-z]{2,3}_';
const nameStart = `(?:(?<!${nameCharacter})|(?<=${localClassPrefix})|(?<=%2F))`;

// ABAP names are in lower or upper case; only CDS names mix both, e.g. ZBFW_R_DemoOrder
function keepCase(original, replacement) {
  if (original === original.toLowerCase()) {
    return replacement.toLowerCase();
  }
  return original === original.toUpperCase() ? replacement.toUpperCase() : replacement;
}

// Writes the new name in the form its place needs
function fitName(newName, oldName, textBefore) {
  const name = keepCase(oldName, newName);
  // Local packages and local classes have no namespace
  if (name.startsWith('$') || new RegExp(`${localClassPrefix}$`, 'i').test(textBefore)) {
    return name.replace(/\/.*\//, '');
  }
  // The links of a behavior definition encode the slashes of a namespace, twice where the name is part of a parameter
  if (textBefore.endsWith('%2F')) {
    return name.replaceAll('/', '%252f');
  }
  return textBefore.endsWith('./') ? name.replaceAll('/', '%2F') : name;
}

function buildRules(options) {
  const rules = [];
  if (options.map) {
    const renames = Object.entries(JSON.parse(readFileSync(options.map, 'utf8')));
    const newNames = new Map(renames.map(([oldName, newName]) => [oldName.toUpperCase(), newName]));
    if (newNames.size > 0) {
      // One rule for all names, so that a new name that is also the old name of another object is not renamed again
      const oldNames = [...newNames.keys()].map(escape).join('|');
      rules.push({
        pattern: new RegExp(`${nameStart}(?:${oldNames})(?!${nameCharacter})`, 'gi'),
        replace: (match, offset, line) => fitName(newNames.get(match.toUpperCase()), match, line.slice(0, offset)),
      });
    }
  }
  if (options.code) {
    const code = options.code.toUpperCase();
    // A name starts with the letter, for some object types an abbreviation such as CL_ or BP_, and the code; the
    // name of a local package has a dollar sign in front
    const oldPrefix = `(\\$?)${options['from-letter']}((?:[A-Z]{2}_)?)${options.from}(?![A-Z0-9])`;
    rules.push({
      pattern: new RegExp(`${nameStart}${oldPrefix}`, 'gi'),
      replace: (match, dollarSign, type, offset, line) =>
        fitName(`${dollarSign}${options.prefix}${type}${code}`, match, line.slice(0, offset)),
    });
  }
  return rules;
}

// The patterns for object names in abaplint.jsonc start with the letter, e.g. "^Z(C(L|X)|BP_)" or "^EZ"
function buildLintRules(options) {
  if (!options.code) {
    return [];
  }
  const { prefix } = options;
  const pattern = new RegExp(`(?<="\\^)(E?)${options['from-letter'].toUpperCase()}`, 'g');
  if (!('namespace' in options)) {
    return [{ pattern, replace: (match, lockObject) => `${lockObject}${prefix}` }];
  }
  return [
    { pattern, replace: (match, lockObject) => `${prefix}${lockObject}` },
    // "errorNamespace": "^(Z|Y|...)" lists the names that must be known
    { pattern: /(?<="\^\()(?=Z\|Y\|)/g, replace: () => `${prefix}|` },
    // "ownTables": "^[yz]" is a pattern for names, all others with [yz] are for files
    { pattern: /(?<="\^)\[yz\]/g, replace: () => prefix },
    { pattern: /\[yz\]/g, replace: () => prefix.toLowerCase().replaceAll('/', '#') },
  ];
}

function escape(text) {
  return text.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

function rename(text, rules) {
  let result = text;
  for (const rule of rules) {
    result = result.replace(rule.pattern, rule.replace);
  }
  return result;
}

// Renames line by line. A line that is aligned with text behind a renamed name moves together with that text:
//   zcl_bfw_factory=>get( name = order
//                         kind = classic ).
function renameLines(text, rules) {
  // The lines around the current one, each indented at least as far as the one before
  const outerLines = [];
  return text.split('\n').map((line) => {
    // Not /\S/, which takes the byte order mark of the abapGit files for a blank
    const indentation = line.search(/[^ ]/);
    if (indentation < 0) {
      return line;
    }
    while (outerLines.length > 0 && outerLines.at(-1).indentation > indentation) {
      outerLines.pop();
    }
    let shift = 0;
    if (outerLines.length > 0) {
      const outer = outerLines.at(-1);
      const textBefore = outer.line.slice(0, indentation);
      shift = outer.shift + rename(textBefore, rules).length - textBefore.length;
    }
    outerLines.push({ line, indentation, shift });
    return ' '.repeat(indentation + shift) + rename(line.slice(indentation), rules);
  }).join('\n');
}

function listFiles(folder) {
  if (!existsSync(folder)) {
    return [];
  }
  return readdirSync(folder).flatMap((entry) => {
    const path = join(folder, entry);
    return statSync(path).isDirectory() ? listFiles(path) : [path];
  });
}

function checkLengths(files) {
  const problems = [];
  for (const file of files) {
    const match = /^(.+?)\.(clas|intf|prog|msag|ddls|tabl|ttyp|dtel|doma|devc)\.xml$/.exec(basename(file.target));
    if (match) {
      const name = match[1].replace(/#/g, '/');
      const isDatabaseTable = match[2] === 'tabl' && /<TABCLASS>TRANSP<\/TABCLASS>/.test(file.content);
      const limit = isDatabaseTable ? databaseTableLimit : lengthLimits[match[2]];
      if (name.length > limit) {
        problems.push(`${match[2].toUpperCase()} ${name.toUpperCase()} has ${name.length} characters, at most ${limit} are allowed`);
      }
    }
  }
  return problems;
}

function main() {
  const options = parseArguments(process.argv.slice(2));
  const rules = buildRules(options);
  const lintRules = [...rules, ...buildLintRules(options)];
  const candidates = [
    ...sourceFolders.flatMap((folder) => listFiles(join(root, folder))),
    ...sourceFiles.map((file) => join(root, file)).filter((file) => existsSync(file)),
  ];

  const files = candidates.map((source) => {
    const path = relative(root, source);
    const bytes = readFileSync(source);
    // Images and other binary files are no valid UTF-8 and keep their content
    const original = isUtf8(bytes) ? bytes.toString('utf8') : undefined;
    const content = original && renameLines(original, path === lintConfiguration ? lintRules : rules);
    // abapGit writes the slashes of a namespace as # in file names
    const isAbapGitFile = path.startsWith('src');
    const fileName = rename(basename(source), rules).replaceAll('/', '#');
    const target = isAbapGitFile ? join(dirname(source), fileName) : source;
    return { source, target, original, content };
  });

  const targets = new Set(files.map((file) => file.target));
  if (targets.size !== files.length) {
    throw new Error('Two files would get the same name');
  }
  for (const file of files) {
    if (file.target !== file.source && existsSync(file.target) && !files.some((other) => other.source === file.target)) {
      throw new Error(`${relative(root, file.target)} already exists`);
    }
  }
  const problems = checkLengths(files);
  if (problems.length > 0) {
    throw new Error(`Names too long after renaming:\n  ${problems.join('\n  ')}`);
  }

  const changed = files.filter((file) => file.content !== file.original || file.target !== file.source);
  for (const file of changed) {
    const from = relative(root, file.source);
    const to = relative(root, file.target);
    console.log(from === to ? `changed  ${from}` : `renamed  ${from} -> ${to}`);
  }
  console.log(`${changed.length} file(s) ${options.dryRun ? 'would change (dry run)' : 'changed'}`);
  if (options.dryRun) {
    return;
  }
  // Two phases, so that a chain like A -> B and B -> C does not overwrite B
  const moved = changed.filter((file) => file.target !== file.source);
  for (const file of changed.filter((other) => other.content !== other.original)) {
    writeFileSync(file.source, file.content);
  }
  for (const file of moved) {
    renameSync(file.source, `${file.source}.renaming`);
  }
  for (const file of moved) {
    renameSync(`${file.source}.renaming`, file.target);
  }
}

try {
  main();
} catch (error) {
  console.error(error instanceof Error ? error.message : error);
  process.exit(1);
}
