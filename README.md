# bopf-clean-core-wrapper

A wrapper for classic BOPF business objects in ABAP. Its main purpose is to encapsulate BOPF's own APIs: the service
manager, the transaction manager (also the slave transaction manager of the RAP save sequence), the configuration, the
message container and message class, and BOPF's exceptions. Application code calls the wrapper instead.

Without it, code that works with classic BOPF business objects, such as the transportation order `/SCMTMS/TOR` of SAP
Transportation Management (TM), the incident `EHHSS_INCIDENT` of SAP Environment, Health, and Safety (EHS) or the
supplier evaluation `/SRMSMC/BO_SEV` of SAP Supplier Lifecycle Management (SLC), talks to the BOPF service manager
directly: node, association and action keys from constant interfaces, generic data references, and its own handling
of messages, locks and the transaction. The wrapper hides that behind two parts:

- An **engine** that works with any classic BOPF business object. Business objects, nodes, associations, actions,
  queries and alternative keys are addressed by name and resolved at runtime from the BOPF configuration, including
  cross-BO associations and the nodes of dependent objects such as text collections.
- A **generator** that writes a typed facade class per business object for the nodes, associations and actions you
  select, one by one or all at once with a pattern, e.g. `read_root( keys )` returning the node's own table type.
  The facade holds no logic; after an upgrade you generate it again.

![Engine and facade generator: at design time the report generates a typed facade from the BOPF configuration; at runtime your code calls the facade, the facade calls the engine, and the engine calls the BOPF APIs](docs/images/overview.svg)

> **Status: v1.2.0.** Tested so far on S/4HANA 2025 FPS01 (SAP_BASIS 816) with the TM transportation order
> `/SCMTMS/TOR` and the BOPF demo business object `/BOBF/DEMO_SALES_ORDER`, including the RAP demo, and on S/4HANA
> 2023 FPS01 (SAP_BASIS 758) with the BOPF demo, also including the RAP demo. What v1.2.0 adds, customer enhancements
> in the generator, was tested on S/4HANA 2023 only.

## Clean Core level B/C

The wrapper calls only classic APIs, Clean Core level B: `/BOBF/IF_TRA_SERVICE_MANAGER`,
`/BOBF/IF_TRA_TRANSACTION_MGR`, `/BOBF/IF_TRA_SLAVE_TRANS_MGR`, `/BOBF/IF_FRW_CONFIGURATION`, `/BOBF/CL_FRW_FACTORY`,
`/BOBF/IF_FRW_MESSAGE` with its messages (`/BOBF/CM_FRW`), `/BOBF/CX_FRW`, the factories of the managers and BOPF's
constants interfaces. Not classified, so level C, are only:

- the DDIC types in the signatures of these APIs, such as `/BOBF/T_FRW_KEY`, and `/BOBF/CX_FRW_CONTRCT_VIOLATION`,
  which BOPF raises when a call breaks its contract;
- the artifacts of the business object itself: its node table types (`/SCMTMS/T_TOR_ROOT_K`), which the generated
  facades necessarily build in, and its constants interfaces (`/SCMTMS/IF_TOR_C`), which the wrapper does not need,
  but callers may;
- in the generator, a development tool: the object directory `TADIR`, BOPF's model tables (`/BOBF/OBM_BO`,
  `/BOBF/OBM_NODE`, `/BOBF/OBM_ASSOC`, `/BOBF/OBM_ALTKEY`, `/BOBF/OBM_QUERY`, `/BOBF/ACT_LIST`) and
  `RS_WORKING_OBJECTS_ACTIVATE`.

## Quick start

**You need** a system with classic BOPF and [abapGit](https://abapgit.org); tested so far on SAP_BASIS 758 and 816
(S/4HANA 2023 and 2025).

1. **Import the ABAP objects.** In abapGit, create an online repository with the URL of this repository in a package
   of your choice, for example the local package `$ZBFW`, and pull. Or import the zip of a
   [release](https://github.com/abat-TAO/bopf-clean-core-wrapper/releases) as an offline repository.
2. **Generate a facade** for your business object with the report `ZBFW_FACADE_GENERATOR`, see
   [Facade generator](#facade-generator).
3. **Call it.** The demo facade `ZCL_BFW_DEMO_SO_FACADE` for `/BOBF/DEMO_SALES_ORDER` is part of the repository:

   ```abap
   DATA(sales_orders) = NEW zcl_bfw_demo_so_facade( ).
   DATA(orders) = sales_orders->query_select_all( maximum_rows = 10 ).
   DATA(items) = sales_orders->read_items( CORRESPONDING #( orders ) ).
   ```

**Other object names.** All objects are named `ZCL_BFW_*`, `ZIF_BFW_*`, `ZCX_BFW_*`, `ZBP_BFW_*` or `ZBFW*`. If these
names are taken in your system, clone the repository and rename it from its root before the import:

```bash
node tools/rename.mjs --code XY --dry-run   # preview
node tools/rename.mjs --code XY             # ZCL_BFW_ → ZCL_XY_, ZBFW_ → ZXY_; --letter Y also changes Z → Y
node tools/rename.mjs --namespace /ABCD/    # ZCL_BFW_ → /ABCD/CL_BFW_, ZBFW_ → /ABCD/BFW_
```

The script renames all abapGit files and their contents, the documentation and the name patterns in `abaplint.jsonc`,
and checks SAP's name length limits. The IDs of the demo data, such as `BFW-FIXTURE-CUSTOMER-1`, stay.
`--map renames.json` renames single objects. Then push your copy to your own Git repository and import it from there,
or zip it (with `.abapgit.xml` and `src/`) and import it as an offline repository.

`--namespace` puts the objects into your own namespace, which must be set up in the SAP system with its license key.
In Git Bash on Windows, leave out the slashes (`--namespace ABCD`). With the code `BFW`, the namespace may have at
most four characters between the slashes; for a longer one, add a shorter `--code` or shorten names with `--map`.
The import of a copy in a namespace was tested on S/4HANA 2025, without the demo package.

## Facade generator

The report `ZBFW_FACADE_GENERATOR` writes the typed facade class for one business object. Enter the class, the
business object and the package, and list what the facade offers: the nodes to read and to change, the associations,
alternative keys, actions and queries, each as `NAME` or `NODE.NAME`, optionally with `= alias` as the method name.
A pattern such as `*` takes all names of a kind, e.g. every action of the business object; method names that would
be too long or taken are named automatically and keep their names when you generate the facade again. What customer
enhancements added to the business object only gets into the facade if you include them by name. A facade in your own
namespace also stays free of other customer objects (Y or Z), and a facade that is transported uses nothing from a
local package. F4 lists the names of the business object. F8 generates and activates the class. To change a facade
later, or after an upgrade, enter its name: the report loads its selection.

![Selection screen of ZBFW_FACADE_GENERATOR with the demo facade loaded](docs/images/generator-selection-screen.png)

**[Facade generator tutorial](docs/facade-generator.md):** the selection screen field by field, entries, patterns and
aliases, which method each entry generates, three worked examples (the BOPF demo sales order, selected entries of the TM
transportation order, and everything of it), regenerating a facade, and every error message with its fix.

## Usage

**Engine.** `ZCL_BFW_FACTORY=>get_business_object( name )` returns the engine for one business object
(`ZIF_BFW_BUSINESS_OBJECT`). Nodes of a dependent object are qualified with their delegated node, e.g.
`ROOT_LONG_TEXT.CONTENT`. Keys are tables of `SYSUUID_X16` (`ZIF_BFW_BUSINESS_OBJECT=>KEYS`); the rows you pass may
have any line type whose components exist in the node:

```abap
DATA items TYPE /bobf/t_demo_sales_order_itm_k.
zcl_bfw_factory=>get_business_object( `/BOBF/DEMO_SALES_ORDER` )->read_by_association(
  EXPORTING node        = `ROOT`
            association = `ITEM`
            keys        = order_keys
  IMPORTING rows        = items
            messages    = DATA(messages) ).
```

Business messages are returned, with the business object, node and key they belong to; technical errors raise
`ZCX_BFW_ACCESS` (unchecked). `FAILED_KEYS` lists what BOPF did not read or change, e.g. locked instances; a change
with a consistency error is kept by BOPF and only reported in the messages.

**Facades.** A generated facade calls the engine with the names you selected and types its methods with the
business object's own table types: `read_<node>`, `read_<node>_<association>`, `query_<query>`,
`execute_<action>`, `create_`, `update_` and `delete_<node>`; an alias replaces the name after the prefix. With the
demo facade:

```abap
DATA(sales_orders) = NEW zcl_bfw_demo_so_facade( ).
DATA(orders) = sales_orders->query_select_all( maximum_rows = 10 ).
" A path is followed by chaining single-hop calls: orders -> items -> products
DATA(items) = sales_orders->read_items( CORRESPONDING #( orders ) ).
DATA(products) = sales_orders->read_item_product_root( CORRESPONDING #( items ) ).
```

**Changes and save.** Changes go into BOPF's transactional buffer; `ZCL_BFW_FACTORY=>get_transaction( )` saves or
discards all of them. With `sales_orders` and `items` from above:

```abap
sales_orders->update_item( EXPORTING rows        = items
                           IMPORTING failed_keys = DATA(failed_keys)
                                     messages    = DATA(update_messages) ).
TRY.
    DATA(save_messages) = zcl_bfw_factory=>get_transaction( )->save( ).
  CATCH zcx_bfw_save_rejected INTO DATA(rejection).
    " BOPF rejected the save and discarded all changes; rejection->get_messages( ) tells why
ENDTRY.
```

**RAP.** An unmanaged RAP business object can implement its handlers with the engine or a facade (lock handler:
`read( ... for_update = abap_true )`). Its saver calls `ZCL_BFW_FACTORY=>get_rap_transaction( )` in each phase of
the same name, so BOPF saves in the RAP save sequence and RAP commits: `finalize`, `check_before_save`,
`adjust_numbers` (RAP calls it only with late numbering; otherwise `save` draws the numbers), `save`, `cleanup` and
`cleanup_finalize`. `REJECTED` goes into FAILED, the messages go into REPORTED with
`ZCL_BFW_RAP_MESSAGE=>from_messages( )`, which keeps BOPF's texts complete. An excerpt of the behavior pool
`ZBP_BFW_R_DEMOORDER` of the demo `ZBFW_R_DEMOORDER`, an unmanaged RAP business object on the demo sales order:

```abap
" Handler class lhc_order: reading for update locks the BOPF instances
METHOD lock.
  zcl_bfw_factory=>get_business_object( `/BOBF/DEMO_SALES_ORDER` )->read(
    EXPORTING node        = `ROOT`
              keys        = VALUE #( FOR requested IN keys ( key = requested-OrderKey ) )
              for_update  = abap_true
    IMPORTING failed_keys = DATA(failed_keys)
              messages    = DATA(messages) ).
  LOOP AT keys ASSIGNING FIELD-SYMBOL(<locked>).
    IF line_exists( failed_keys[ key = <locked>-OrderKey ] ).
      INSERT VALUE #( OrderKey    = <locked>-OrderKey
                      %fail-cause = if_abap_behv=>cause-locked ) INTO TABLE failed-order.
    ENDIF.
  ENDLOOP.
  " Same mapping as report_late below, for REPORTED EARLY
  lcl_sales_order=>report( EXPORTING messages = messages
                           CHANGING  reported = reported ).
ENDMETHOD.

" Saver class lsc_zbfw_r_demoorder: each phase calls the RAP transaction
METHOD check_before_save.
  zcl_bfw_factory=>get_rap_transaction( )->check_before_save( IMPORTING rejected = DATA(rejected)
                                                                        messages = DATA(messages) ).
  lcl_sales_order=>report_late( EXPORTING messages = messages
                                CHANGING  reported = reported ).
  IF rejected = abap_true.
    " Root instances with an error fail; if BOPF names none, all instances changed in the transaction fail
    lcl_sales_order=>fail_refused_save( EXPORTING messages = messages
                                        CHANGING  failed   = failed ).
  ENDIF.
ENDMETHOD.

METHOD save.
  lcl_sales_order=>report_late( EXPORTING messages = zcl_bfw_factory=>get_rap_transaction( )->save( )
                                CHANGING  reported = reported ).
ENDMETHOD.

METHOD cleanup.
  zcl_bfw_factory=>get_rap_transaction( )->cleanup( ).
  lcl_sales_order=>forget_changes( ).
ENDMETHOD.

" Helper class lcl_sales_order: messages of a root instance belong to the RAP instance, all others to the transaction
METHOD report_late.
  DATA(rap_messages) = zcl_bfw_rap_message=>from_messages( messages ).
  LOOP AT rap_messages ASSIGNING FIELD-SYMBOL(<rap_message>).
    IF <rap_message>-node = `ROOT` AND <rap_message>-key IS NOT INITIAL.
      INSERT VALUE #( OrderKey = <rap_message>-key
                      %msg     = <rap_message>-message ) INTO TABLE reported-order.
    ELSE.
      INSERT <rap_message>-message INTO TABLE reported-%other.
    ENDIF.
  ENDLOOP.
ENDMETHOD.
```

The other handlers (create, update, delete, read), `finalize` and `cleanup_finalize` are in the demo; the console
run `ZCL_BFW_RAP_DEMO_RUN` shows the whole cycle with EML.

## Known limitations

- Tested so far only on SAP_BASIS 758 and 816 (S/4HANA 2023 and 2025); older releases are not tested yet.
- Tested business objects so far: the TM transportation order and the BOPF demo. Other classic BOPF business
  objects, e.g. of EHS or SLC, are not tested yet; issues and pull requests with findings are welcome.
- Callers in Standard ABAP only. ABAP for Cloud Development is not supported yet.
- RAP: only unmanaged RAP business objects without draft.
- A save can be refused only for business objects with a consistency group. The TM transportation order has one;
  the BOPF demo sales order has none, so its consistency validations only report.
- Query classes apply sorting and paging only if they implement them. BOPF's generic queries do; TM's
  `ROOT_ELEMENTS` sorts and limits the rows but ignores the start row.
- With a sorted node table type, such as TM's `_K` types, a facade's query result is in key order. For the order of
  the query, call the engine with a standard table.
- No path API: follow paths by chaining single-hop facade calls.

## Contributing

Issues and pull requests are welcome. Checks, tests and releases: [docs/development.md](docs/development.md).

## License

[MIT](LICENSE).
