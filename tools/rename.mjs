#!/usr/bin/env node
// Renames the objects of this repository before they are imported into an SAP system, for example when
// the project code BFW collides with existing objects there.
//
//   node tools/rename.mjs --code XY [--letter Y] [--from BFW] [--from-letter Z] [--dry-run]
//   node tools/rename.mjs --map renames.json [--dry-run]
//
// --code replaces the project code in all names: ZCL_BFW_ → ZCL_XY_, ZBP_BFW_ → ZBP_XY_, ZBFW_ → ZXY_, the message
// class ZBFW → ZXY and the package $ZBFW → $ZXY. --letter changes the customer namespace letter (Z or Y) at the
// same time. --from and --from-letter name the current code and letter, for a repository that was renamed before.
// --map renames single objects; the file maps old names to new names, e.g. {"ZCL_BFW_FACTORY": "ZCL_BFW_FACTORIES"}.
// A CDS name that the sources write in mixed case gets the spelling of the new name in that file.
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
    } else if (['--code', '--letter', '--from', '--from-letter', '--map'].includes(argument)) {
      options[argument.slice(2)] = argv[index + 1];
      index += 1;
    } else {
      throw new Error(`Unknown argument ${argument}`);
    }
  }
  if (!options.code && !options.map) {
    throw new Error('Pass --code <new project code> or --map <file with old and new names>');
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
  return options;
}

// Characters that belong to an ABAP name
const nameCharacter = '[A-Za-z0-9_$]';

// Inside a longer name, an object name starts only after the prefix of a local class (lsc_zbfw_r_demoorder) and after
// an encoded slash in the links of a behavior definition (%2Fzbfw_r_demoorder)
const nameStart = `(?:(?<!${nameCharacter})|(?<=\\bl[a-z]{2,3}_)|(?<=%2F))`;

// ABAP names are in lower or upper case; only CDS names mix both, e.g. ZBFW_R_DemoOrder
function keepCase(original, replacement) {
  if (original === original.toLowerCase()) {
    return replacement.toLowerCase();
  }
  return original === original.toUpperCase() ? replacement.toUpperCase() : replacement;
}

function buildRules(options) {
  const rules = [];
  if (options.map) {
    const renames = JSON.parse(readFileSync(options.map, 'utf8'));
    for (const [oldName, newName] of Object.entries(renames)) {
      rules.push({
        pattern: new RegExp(`${nameStart}${escape(oldName)}(?!${nameCharacter})`, 'gi'),
        replace: (match) => keepCase(match, newName),
      });
    }
  }
  if (options.code) {
    const letter = options.letter.toUpperCase();
    const code = options.code.toUpperCase();
    // A name starts with the letter, for some object types an abbreviation such as CL_ or BP_, and the code; the
    // name of a local package has a dollar sign in front
    const oldPrefix = `(\\$?)${options['from-letter']}((?:[A-Z]{2}_)?)${options.from}(?![A-Z0-9])`;
    rules.push({
      pattern: new RegExp(`${nameStart}${oldPrefix}`, 'gi'),
      replace: (match, dollarSign, type) => keepCase(match, `${dollarSign}${letter}${type}${code}`),
    });
  }
  return rules;
}

// The patterns for object names in abaplint.jsonc start with the letter, e.g. "^Z(C(L|X)|BP_)" or "^EZ"
function buildLintRules(options) {
  const letter = options.letter.toUpperCase();
  const pattern = new RegExp(`(?<="\\^E?)${options['from-letter'].toUpperCase()}`, 'g');
  return options.code ? [{ pattern, replace: () => letter }] : [];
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
    const isAbapGitFile = path.startsWith('src');
    const target = isAbapGitFile ? join(dirname(source), rename(basename(source), rules)) : source;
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
