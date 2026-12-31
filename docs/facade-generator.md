# Facade generator: tutorial

The report `ZBFW_FACADE_GENERATOR` writes a typed **facade class** for one classic BOPF business object. You select
the nodes, associations, alternative keys, actions and queries you need, one by one or all of a kind with a pattern
such as `*`; the report generates one method per entry, typed with the business object's own table types, e.g.
`read_root( keys )` returning the root node's table type.

A facade holds no logic: every method only calls the engine `ZIF_BFW_BUSINESS_OBJECT` with the names you selected.
So you never edit a facade by hand. To add a method, or after an upgrade changed the business object, you change the
selection and generate the class again.

![Engine and facade generator](images/overview.svg)

- [Before you start](#before-you-start)
- [The selection screen](#the-selection-screen)
- [Patterns](#patterns)
- [Customer and local objects](#customer-and-local-objects)
- [Entries and the methods they generate](#entries-and-the-methods-they-generate)
- [Automatic names](#automatic-names)
- [Generate](#generate)
- [Example 1: the BOPF demo sales order](#example-1-the-bopf-demo-sales-order)
- [Example 2: the TM transportation order](#example-2-the-tm-transportation-order)
- [Example 3: everything of the TM transportation order](#example-3-everything-of-the-tm-transportation-order)
- [Change or regenerate a facade](#change-or-regenerate-a-facade)
- [Error messages](#error-messages)
- [Limits](#limits)

## Before you start

- The wrapper is imported (see the [README](../README.md#quick-start)), and you work in a development system: the
  report creates the class with the class builder and activates it.
- The business object is a **classic** BOPF business object. RAP-based and CDS-based BOPF business objects are
  refused. To browse a business object, its nodes, associations and actions, use transaction `BOBX` (or `BOB`).
- You know the package of the new class. A transportable package needs a workbench request; a local package
  (`$...`) does not.

## The selection screen

![Selection screen of ZBFW_FACADE_GENERATOR with the demo facade ZCL_BFW_DEMO_SO_FACADE loaded](images/generator-selection-screen.png)

The screen above shows the demo facade of [example 1](#example-1-the-bopf-demo-sales-order) after its name was
entered: the report loaded the business object, the package and the entries; each select-option shows its first
entry. The picture is older than the last two select-options, **Dependent objects** and **Include customer
enhancements**. The first block names the class and where it goes:

| Field | Meaning |
| --- | --- |
| **Facade class** (required) | Name of the class to create or change, at most 30 characters, e.g. `ZCL_SO_FACADE`. Enter the name of an existing facade and press Enter to load its selection, see [Change or regenerate a facade](#change-or-regenerate-a-facade). |
| **Business object** | Name of the business object, e.g. `/BOBF/DEMO_SALES_ORDER`. |
| **Package** | Package of a new class. An existing class keeps its package. |
| **Transport request** | Workbench request for a transportable package; empty for a local package. |

The second block, "Entries: NAME or NODE.NAME [= alias], or a pattern such as *", holds the entries. Each
select-option is one kind of entry, one entry per line:

| Select-option | Entry | Example |
| --- | --- | --- |
| **Read nodes** | `NODE` | `ROOT` |
| **Writable nodes** | `NODE` | `ITEM` |
| **Associations** | `NODE.ASSOCIATION` | `ROOT.ITEM` |
| **Alternative keys** | `NODE.KEY` | `ROOT.ORDER_ID` |
| **Actions** | `NODE.ACTION` | `ROOT.DELIVER` |
| **Queries** | `NODE.QUERY` | `ROOT.SELECT_ALL` |
| **Dependent objects** | the name of a dependent object; limits the [patterns](#patterns) | `ROOT_LONG_TEXT` |
| **Include customer enhancements** | the name of a [customer enhancement](#customer-enhancements); lets the facade use what it added to the business object | `ZENH_TOR` |

A select-option holds any number of entries: the arrow button next to the field opens the multiple selection, one
entry per line on the tab "Select Single Values":

![Multiple selection of the select-option Associations with five entries](images/generator-multiple-selection.png)

Rules for the entries:

- Names are the BOPF names; upper or lower case does not matter, also for the alias (the screen may show
  `ROOT.ITEM = ITEMS`; the method is `read_items`).
- **Nodes of a dependent object** (text collection, attachment folder, ...) are qualified with their delegated node:
  `TEXTCOLLECTION.TEXT`. The delegated node alone, e.g. `TEXTCOLLECTION`, is the root of the dependent object. An
  association from such a node puts the association name after it: `TEXTCOLLECTION.TEXT.TEXT_CONTENT`.
- **Alias:** `= alias` after the name sets the method name after its prefix: `ROOT.ITEM = items` becomes
  `read_items` instead of `read_root_item`. An alias consists of letters, digits and underscores.
- **F4 help** on every select-option lists the names of the business object entered above (no Enter needed) with an
  info column: the node table type, the target node of an association, the table type of an alternative key, the
  parameter and result types of an action, the selection structure of a query, the business object of a dependent
  object, or what a customer enhancement enhances and its package. Choose one or several; they are added without
  duplicates and without an alias.
- F4 and patterns list only the business object's own actions, not BOPF's framework actions such as `LOCK_ROOT` or
  `SAVE_ROOT`: the facade's `create_`, `update_` and `delete_` methods, the engine's read for update and the
  transaction cover them. An entry such as `ROOT.LOCK_ROOT` still works.

## Patterns

A pattern selects every name of its select-option that matches: `*` stands for any characters, `+` for exactly one.
Type it like a name.

- `*` in **Actions** selects all actions of the business object, `ROOT.*` all actions of the root node.
- The tab "Exclude Single Values" of the multiple selection leaves names or patterns out again, e.g. `*.TO_PARENT`
  and `*.TO_ROOT` in **Associations**.
- **Dependent objects** decides which dependent objects the patterns cover, by their name as in the entries, e.g.
  `ROOT_LONG_TEXT` or `TEXTCOLLECTION`. Empty means all of them. `*ADDRESS` on its tab "Exclude Single Values"
  leaves out every dependent object whose name ends with ADDRESS, in all six select-options at once.
- A pattern has no alias. To name one of its methods yourself, add that name as an entry of its own with an alias:
  an entry wins over a pattern. Exclusions and **Dependent objects** do not affect entries.
- A name that a pattern finds but that cannot be built, e.g. because a data type is missing, is left out and listed
  in the result; so are [customer and local objects](#customer-and-local-objects) that the facade must not use. A
  pattern that matches no name at all is an error.

A pattern often selects names whose methods would be longer than 30 characters; the generator names them, see
[Automatic names](#automatic-names). A facade generated from patterns lists everything it expanded in its static
method `GET_RESOLVED_SELECTION`.

## Customer and local objects

F4 and patterns also find what enhancements in your system added to the business object: nodes and actions of a
customer project, or something that somebody only tries out in a local package. In a system without them, their methods
fail, and if one of their data types is missing, the whole facade does not compile. So the generator keeps such objects
out unless you ask for them.

What a pattern finds and the facade must not use is left out, and the result lists it with the reason. An entry that
you enter by its name is an error then: nothing is generated.

### Customer enhancements

An enhancement whose name in BOPF starts with Y or Z is a customer enhancement. What it added to the business object, or
to one of its dependent objects, only gets into a facade if you name the enhancement in **Include customer
enhancements**. This holds for every facade, whatever its own name is:

| Include customer enhancements | The facade can use what was added by |
| --- | --- |
| empty | no customer enhancement |
| `ZENH_TOR` | `ZENH_TOR` |
| `Z*` | all enhancements that start with Z |
| `*` | all customer enhancements |

- The field adds no methods itself: the patterns and entries of the other select-options decide which methods the facade
  gets. `*` in **Actions** together with `ZENH_TOR` generates the actions of the business object and those that
  `ZENH_TOR` added.
- The tab "Exclude Single Values" leaves enhancements out again: `*` together with `ZENH_TEST` on that tab includes all
  but this one.
- Enhancements of SAP or a partner, i.e. all others, are always included.
- Two enhancements can add an action with the same name to the same node. BOPF decides which one runs, so the facade
  gets this action only if you include all customer enhancements that added it.

### Other customer objects and local objects

For everything else, the name and the package of the facade decide:

| Facade class | Other customer objects (Y or Z) | Local objects (package `$...`) |
| --- | --- | --- |
| In a namespace, e.g. `/ABCD/CL_TOR_READ` | left out | left out, unless the facade is local itself |
| `Z...` or `Y...`, e.g. `ZCL_TOR_READ` | allowed | left out, unless the facade is local itself |

- An entry that no included customer enhancement added is a **customer object** if its class, a data type that its
  method needs, the business object behind its dependent object or a part of its name starts with Y or Z. Names that a
  business object of SAP or a partner uses itself do not count, e.g. `YARD_TASK` in SAP Yard Logistics. A customer
  business object itself is an error for a facade in a namespace.
- An entry is **local** if the enhancement that added it, its class or a data type that its method needs is in a local
  package. So a facade that is transported cannot include a local enhancement.
- The wrapper's own objects are not checked. For a facade in a namespace, import the wrapper into the namespace too,
  see "Other object names" in the [README](../README.md#quick-start).

## Entries and the methods they generate

`<...>` stands for the entry with dots replaced by underscores, in lower case; an alias replaces it, and so does an
[automatic name](#automatic-names) if the method name would be too long or taken.

| Entry | Method | Parameters |
| --- | --- | --- |
| Read node `ROOT` | `read_root` | `keys`; returns the node table type |
| Writable node `ITEM` | `create_item` | changing `rows`; exporting `failed_keys`, `messages` |
| | `update_item` | `rows`, optional `changed_fields`; exporting `failed_keys`, `messages` |
| | `delete_item` | `keys`; exporting `failed_keys`, `messages` |
| Association `ROOT.ITEM` | `read_root_item` | `keys`, optional `filter` (only for an association with parameters, e.g. a language); returns the table type of the target node |
| Alternative key `ROOT.ORDER_ID` | `read_root_by_order_id` | `values` of the key's table type; returns the node table type |
| Action `ROOT.DELIVER` | `execute_deliver` | optional `keys` (empty for a static action), optional `parameters` (if the action has a parameter structure); exporting `rows` (if the action has a result), `failed_keys`, `messages` |
| Query `ROOT.SELECT_ALL` | `query_select_all` | optional `selection_parameters`, `filter_keys`, `maximum_rows`, `sorting`, `paging`; returns the node table type |

Actions and queries are named without their node. Keys are tables of type `/BOBF/T_FRW_KEY`; messages have the type
`ZIF_BFW_BUSINESS_OBJECT=>MESSAGES`. Each facade also gets a `constructor`, which takes the engine for the business
object from `ZCL_BFW_FACTORY`, and a static method `get_selection`, which returns the selection the class was
generated from.

The short text of each method in the class builder (SE24) is its whole entry, e.g. `Association ROOT.ITEM`, so you
can look up what a shortened method name stands for. A short text has at most 60 characters: a longer one leaves out
the kind, and if the name alone is still too long, its beginning.

What the parameters mean, e.g. which keys end up in `failed_keys`, is described at the methods of
`ZIF_BFW_BUSINESS_OBJECT` that the facade calls.

## Automatic names

A method name has at most 30 characters and is unique in its class. If the name of an entry without alias would be
longer or is already taken, the generator names the entry itself:

1. **Same name:** entries with the same name are told apart, an association by `to_` in front of its last part, an
   action or query by its node. The node `EXECUTIONNOTES.TEXT` keeps `read_executionnotes_text`, the association
   `EXECUTIONNOTES.TEXT` becomes `read_executionnotes_to_text`. `ROOT.ADD_FU_BY_FUID` and `ITEM_TR.ADD_FU_BY_FUID`
   become `execute_root_add_fu_by_fuid` and `execute_item_tr_add_fu_by_fuid`.
2. **Too long:** each part of the name is shortened to its beginning, or to its beginning and its last word, and
   keeps at least three characters. The association, alternative key, action, query or the node itself keeps most,
   its own node less, and the nodes above that can disappear. `ACTIVITY_CONTROL.TO_PARENT` becomes
   `read_activity_contro_to_parent`, `TRANSPORTCHARGES_INTERNAL.CHARGEITEM` becomes `read_internal_chargeitem`.
3. **Not mistakable:** among the short names, the generator prefers one that no other entry could have as well.
   `ROOT.CALC_TRANSPORTATION_CHARGES` and `ROOT.CALC_TRANSPORTATION_CHARGES_IN` become
   `execute_calc_transport_charges` and `execute_calc_transportation_in`; `execute_calc_transportation_ch` could be
   either of them.
4. **Number:** if two entries still get the same name, the second one ends with a number, e.g. `_2`.

An automatic name therefore depends on the other entries: the same entry can have another one in another facade. The
result list shows every name the generator gave. For the methods you call often, an alias of your own is clearer:
`ROOT.CALC_TRANSPORTATION_CHARGES = calc_charges`. An alias that is too long or already taken is an error.

Names stay when you generate a facade again: every method keeps its name, also one the generator gave; only new
entries are named. A facade with automatic names or patterns remembers them in its static method
`GET_RESOLVED_SELECTION`, one line per entry, with `auto` in front of a name the generator gave.

## Generate

Press **F8**. The report checks the selection against the business object, writes the class and activates it. The
result list shows `ZCL_SO_FACADE was generated and activated with 9 methods` followed by one line per method; if the
class existed before, only the new methods and the methods that are gone. Then follow the names the generator gave
and the names a pattern found but left out, with the reason, if any.

If anything is wrong, it shows `ZCL_SO_FACADE: not generated or not activated` and one line per problem; see
[Error messages](#error-messages). Problems in the selection are found before anything is written.

## Example 1: the BOPF demo sales order

The repository contains the facade `ZCL_BFW_DEMO_SO_FACADE`, generated for `/BOBF/DEMO_SALES_ORDER` with this
selection:

| Select-option | Entries |
| --- | --- |
| Read nodes | `ROOT`, `ITEM`, `ROOT_TEXT`, `ROOT_LONG_TEXT.CONTENT` |
| Writable nodes | `ITEM` |
| Associations | `ROOT.ITEM = items`, `ROOT.CUSTOMER_ROOT = customers`, `ROOT.ROOT_LONG_TEXT`, `ROOT.ROOT_TEXT`, `ITEM.PRODUCT_ROOT` |
| Alternative keys | `ROOT.ORDER_ID = orders_by_id` |
| Actions | `ROOT.DELIVER`, `ROOT.ARCHIVE` |
| Queries | `ROOT.SELECT_ALL`, `ROOT.SELECT_BY_ELEMENTS` |

Some of the generated methods:

```abap
methods READ_ROOT
  importing
    !KEYS type /BOBF/T_FRW_KEY
  returning
    value(RESULT) type /BOBF/T_DEMO_SALES_ORDER_HDR_K .
methods READ_ITEMS
  importing
    !KEYS type /BOBF/T_FRW_KEY
  returning
    value(RESULT) type /BOBF/T_DEMO_SALES_ORDER_ITM_K .
methods READ_ROOT_ROOT_TEXT
  importing
    !FILTER type /BOBF/S_DEMO_LANGUAGE_CODE optional
    !KEYS type /BOBF/T_FRW_KEY
  returning
    value(RESULT) type /BOBF/T_DEMO_SHORT_TEXT_K .
methods READ_ORDERS_BY_ID
  importing
    !VALUES type /BOBF/T_DEMO_SALES_ORDER_ID
  returning
    value(RESULT) type /BOBF/T_DEMO_SALES_ORDER_HDR_K .
methods EXECUTE_DELIVER
  importing
    !KEYS type /BOBF/T_FRW_KEY optional
    !PARAMETERS type /BOBF/S_DEMO_SALES_ORDER_HDR_D optional
  exporting
    !FAILED_KEYS type /BOBF/T_FRW_KEY
    !MESSAGES type ZIF_BFW_BUSINESS_OBJECT=>MESSAGES .
methods UPDATE_ITEM
  importing
    !CHANGED_FIELDS type ZIF_BFW_BUSINESS_OBJECT=>FIELD_NAMES optional
    !ROWS type /BOBF/T_DEMO_SALES_ORDER_ITM_K
  exporting
    !FAILED_KEYS type /BOBF/T_FRW_KEY
    !MESSAGES type ZIF_BFW_BUSINESS_OBJECT=>MESSAGES .
```

`ROOT_TEXT` has a language parameter, so its association read gets the optional `filter`. Calling the facade:

```abap
DATA(sales_orders) = NEW zcl_bfw_demo_so_facade( ).
DATA(orders) = sales_orders->query_select_all( maximum_rows = 10 ).
DATA(items) = sales_orders->read_items( CORRESPONDING #( orders ) ).
" A path is followed by chaining single-hop calls: the products of these items
DATA(products) = sales_orders->read_item_product_root( CORRESPONDING #( items ) ).
DATA(english_texts) = sales_orders->read_root_root_text( keys   = CORRESPONDING #( orders )
                                                         filter = VALUE #( language = 'E' ) ).
```

Changes stay in BOPF's buffer until `ZCL_BFW_FACTORY=>get_transaction( )->save( )`; see the
[README](../README.md#usage).

## Example 2: the TM transportation order

A facade for the transportation order `/SCMTMS/TOR` of SAP Transportation Management (TM) shows the cases where an
alias of your own gives a clearer name than an [automatic name](#automatic-names). This selection was generated and
used on S/4HANA 2025:

| Select-option | Entries |
| --- | --- |
| Read nodes | `ROOT`, `STOP`, `TRANSPORTCHARGES`, `TEXTCOLLECTION`, `TEXTCOLLECTION.TEXT`, `TEXTCOLLECTION.TEXT_CONTENT = text_content` |
| Writable nodes | `ROOT`, `TEXTCOLLECTION`, `TEXTCOLLECTION.TEXT`, `TEXTCOLLECTION.TEXT_CONTENT = text_content` |
| Associations | `ROOT.STOP`, `ROOT.ITEM_TR_CAT_SPECIFIC`, `ROOT.TRANSPORTCHARGES`, `ROOT.BO_SFIR_ROOT`, `ROOT.TEXTCOLLECTION`, `TEXTCOLLECTION.TEXT = texts`, `TEXTCOLLECTION.TEXT.TEXT_CONTENT = text_contents`, `STOP.BO_LOC_LOG` |
| Alternative keys | `ROOT.TOR_ID` |
| Actions | `ROOT.CALC_TRANSPORTATION_CHARGES = calc_charges` |
| Queries | `ROOT.ROOT_ELEMENTS` |

Why the aliases:

- `ROOT.CALC_TRANSPORTATION_CHARGES` would give `execute_calc_transportation_charges`, 35 characters: too long for a
  method name, so the generator would shorten it to `execute_calc_transportation_ch`. With `= calc_charges` it becomes
  `execute_calc_charges`.
- `TEXTCOLLECTION.TEXT_CONTENT` would give `read_textcollection_text_content`, 32 characters. With `= text_content`
  the read is `read_text_content`, and the writable node gives `create_text_content`, `update_text_content` and
  `delete_text_content`.
- The association `TEXTCOLLECTION.TEXT` would give `read_textcollection_text`, the same name as the read of the node
  `TEXTCOLLECTION.TEXT`, so the generator would name it `read_textcollection_to_text`. With `= texts` the association
  read is `read_texts`.

Other entries worth a look:

- `TEXTCOLLECTION` is the text collection, a dependent object; its subnodes are qualified with it.
- `ROOT.ITEM_TR_CAT_SPECIFIC` is an association with parameters, so `read_root_item_tr_cat_specific` gets an
  optional `filter`.
- `ROOT.TOR_ID` gives `read_root_by_tor_id( values )` with the alternative key's table type.
- `ROOT.BO_SFIR_ROOT` is a cross-BO association; the method returns the table type of its target node in the other
  business object.
- `ROOT.ROOT_ELEMENTS` gives `query_root_elements`. TOR's node table types are sorted by `KEY`, so the result comes in
  key order, and this query class applies sorting and the maximum number of rows, but no start row; see
  [Queries](development.md#queries).

## Example 3: everything of the TM transportation order

With patterns, a facade covers a whole business object without listing its names. `/SCMTMS/TOR` has 63 nodes of its
own and 27 dependent objects (text collections, attachment folders, charges and addresses); all of it in one class
would be several thousand methods. The facades below split it by kind, which keeps each class smaller and lets a
caller see only what it uses. All facades of a business object share its engine, i.e. one buffer and one
transaction. Each line is one run of the report:

| Facade class | Entries |
| --- | --- |
| `ZCL_TOR_READ` | Read nodes `*`, Associations `*`, Alternative keys `*`, Queries `*` |
| `ZCL_TOR_CHANGE` | Writable nodes `*` |
| `ZCL_TOR_ACTIONS` | Actions `*` |

Two optional additions in each run:

- **Dependent objects**, tab "Exclude Single Values": `*ADDRESS` leaves out the 13 address objects, whose nodes
  account for most of the automatic names.
- **Associations**, tab "Exclude Single Values": `*.TO_PARENT` and `*.TO_ROOT`, if you navigate only downwards.

What customer enhancements in your system added to the transportation order is not in these facades. To use it, name
the enhancements in **Include customer enhancements**, e.g. `ZENH_TOR`, or enter `*` for all of them; see
[Customer enhancements](#customer-enhancements).

Calling them:

```abap
DATA(tor_read) = NEW zcl_tor_read( ).
DATA(stops) = tor_read->read_root_stop( keys ).
NEW zcl_tor_actions( )->execute_calc_transport_charges( keys = keys ).
zcl_bfw_factory=>get_transaction( )->save( ).
```

The result list of each run shows the names the generator gave; for the methods your application calls often, add
an entry with an alias, e.g. `ROOT.CALC_TRANSPORTATION_CHARGES = calc_charges` under **Actions**, and run the report
for that facade again. After an upgrade, run each facade again: the patterns pick up new names, and the existing
methods keep theirs.

## Change or regenerate a facade

1. Start the report and enter the name of the facade in **Facade class**. Leave the other fields empty.
2. Press Enter. The report loads the business object, the package and all entries with their aliases, patterns and
   exclusions from the facade. It loads only into an otherwise empty screen and only from a class the report
   generated.
3. Change the entries, or keep them after an upgrade, and press F8. The report replaces the class and activates it.

Earlier versions of the generator had no field **Include customer enhancements**: a facade that starts with Z or Y got
everything the customer enhancements had added. When you load such a facade, the report fills the field with the
enhancements that the facade uses, so it keeps its methods. Remove a name to drop what this enhancement added.

Every method keeps its name, also a name the generator gave, unless you give its entry an alias or remove the alias
it had; only new entries are named. After an upgrade, the patterns pick up the names the business object has
gained, and the methods of names it lost disappear. The result list shows both, so you know which callers to check.

The report replaces a class only if it generated it; it recognizes its classes by the first line of
`get_selection`: `" Generated by ZBFW_FACADE_GENERATOR: do not change, regenerate instead`. Changes made by hand are
lost at the next generation, so don't make any: to add logic, write your own class that uses the facade.

The class builder sorts the methods and their parameters alphabetically, so a regenerated class can look different
from the order of the selection.

## Error messages

| Message | What to do |
| --- | --- |
| `Class name ... must have 1 to 30 characters` | Choose a shorter class name. |
| `Line "..." does not have the form: kind name [= alias]` | Check the entry: names consist of letters, digits, `_`, `/` and `.`, patterns also of `*` and `+`; an alias of letters, digits and `_`. |
| `Line "...": association needs a name of the form node.name` (also for alternative keys, actions and queries) | Put the node in front: `ROOT.ITEM`. |
| `Line "...": a pattern, an exclusion, a dependent object or a customer enhancement has no alias` | Remove the alias. To name one method of a pattern, add its name as an entry of its own with the alias. |
| `Line "...": the pattern matches no name of ...` | Check the pattern with F4; `*` and `+` are its only wildcards. |
| `Line "dependent_object ...": matches no dependent object of ...` | Check the name with F4 on **Dependent objects**. |
| `Line "customer_enhancement ...": matches no customer enhancement of ...` | Check the name with F4 on **Include customer enhancements**. Enhancements of SAP or a partner are always included and not listed there. |
| `...: option ... is not supported; enter single values or patterns` | Use the tabs "Select Single Values" and "Exclude Single Values", not ranges or comparisons. |
| `Business object ... does not exist` | Check the name in field Business object, e.g. in `BOBX`. |
| `Business object ... is a RAP BO; only classic BOPF is supported` / `... is CDS-based; ...` | The business object is not classic BOPF; the wrapper does not support it. |
| `<entry>: Node ... does not exist in business object ...` | Check the name with F4. Nodes of a dependent object need their delegated node: `TEXTCOLLECTION.TEXT`. |
| `<entry>: Node name ... is ambiguous in business object ...` | Qualify the node with its delegated node. |
| `<entry>: Association ... does not exist at node ...` (also alternative key, action, query) | The name does not exist at that node; check it with F4. |
| `<entry>: added by the customer enhancement ..., which is not included` | Name the enhancement in **Include customer enhancements**, or remove the entry; see [Customer enhancements](#customer-enhancements). |
| `<entry>: ... is a customer object (Y or Z), which ... must not use` (without an entry: the business object) | A facade in a namespace uses no [other customer objects](#other-customer-objects-and-local-objects); the text names the business object, class, type or name that starts with Y or Z. Remove the entry, or select it in a facade of its own that starts with Z or Y. |
| `<entry>: ... is in the local package ... and would not be transported with ...` | Remove the entry, move the enhancement, class or type to a transportable package, or generate the facade into a local package. |
| `Method name ... is longer than 30 characters; shorten its alias` | Choose a shorter alias; without an alias the generator names the entry itself. |
| `Method name ... is generated twice; change the alias of one of its entries` | An alias gives a name that another entry has; change one of the aliases. |
| `A package is needed` / `Package ... needs a transport request` | Fill in Package, and for a transportable package a request. |
| `Class ... exists and was not generated by ZBFW_FACADE_GENERATOR; nothing was written` | Choose another class name; the report does not overwrite other classes. |
| `The class builder rejected ...`, `Line ...: ...`, `The activation of ... failed ...` | The class could not be written or activated; the inactive version stays. Check it in ADT or SE24 and report an issue with the selection. |

## Limits

- Method names have at most 30 characters; longer ones get an [automatic name](#automatic-names) unless you give an
  alias.
- The facade offers exactly what you selected. Anything else, e.g. a node read with your own row type (projection),
  goes through the engine: `ZCL_BFW_FACTORY=>get_business_object( name )`.
- F4 and patterns leave out BOPF's framework actions such as `LOCK_ROOT`; name one as an entry if you need it.
- The facade's types are the business object's own types (Clean Core level C, see the
  [README](../README.md#clean-core-level-bc)).
- The report is a development tool: it uses the class builder and internal workbench APIs, and generated classes are
  Standard ABAP.
