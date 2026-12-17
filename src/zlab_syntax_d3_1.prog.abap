*&---------------------------------------------------------------------*
*& Report ZLAB_SYNTAX_D3_1
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
REPORT ZLAB_SYNTAX_D3_1.

*----------------------------------------------------------------------*
* Dummy data
*----------------------------------------------------------------------
TYPES:
  ty_amount TYPE p LENGTH 8 DECIMALS 2,

  BEGIN OF ty_sale,
    doc_id    TYPE n LENGTH 6,
    region    TYPE c LENGTH 2,
    category  TYPE c LENGTH 10,
    qty       TYPE i,
    price     TYPE ty_amount,
    END OF ty_sale,

  tt_sales TYPE STANDARD TABLE OF ty_sale WITH EMPTY KEY.

  DATA(lt_sales) = VALUE tt_sales(
    ( doc_id = '101' region = 'PT' category = 'SERVER'  qty = 2 price = '1500.00' )
    ( doc_id = '102' region = 'PT' category = 'NETWORK' qty = 5 price = '200.00'  )
    ( doc_id = '103' region = 'PT' category = 'SERVER'  qty = 1 price = '1800.00' )
    ( doc_id = '104' region = 'ES' category = 'SERVER'  qty = 3 price = '1500.00' )
    ( doc_id = '105' region = 'ES' category = 'STORAGE' qty = 4 price = '600.00'  )
    ( doc_id = '106' region = 'PT' category = 'NETWORK' qty = 2 price = '250.00'  )
  ).


*----------------------------------------------------------------------*
* 1. LOOP AT ... GROUP BY (Composted key, GROUP SIZE e LOOP AT GROUP)
*----------------------------------------------------------------------*
TYPES:
  BEGIN OF ty_summary,
    group_idx TYPE i,
    region    TYPE c LENGTH 2,
    category  TYPE c LENGTH 10,
    orders    TYPE i,
    total_qty TYPE i,
    revenue   TYPE ty_amount,
    END OF ty_summary,

  tt_summary TYPE STANDARD TABLE OF ty_summary WITH EMPTY KEY.

  DATA lt_summary TYPE tt_summary.

LOOP AT lt_sales INTO DATA(ls_sale)
  GROUP BY ( region   = ls_sale-region
             category = ls_sale-category
             cnt      = GROUP SIZE
             idx      = GROUP INDEX )
  ASCENDING
  ASSIGNING FIELD-SYMBOL(<fs_grp>).

  DATA(lv_qty_sum) = 0.
  DATA(lv_rev_sum) = CONV ty_amount( 0 ).

  " only loops lines within the group
  LOOP AT GROUP <fs_grp> ASSIGNING FIELD-SYMBOL(<fs_member>).
    lv_qty_sum = lv_qty_sum + <fs_member>-qty.
    lv_rev_sum = lv_rev_sum + ( <fs_member>-qty * <fs_member>-price ).
  ENDLOOP.

  APPEND VALUE #(
    group_idx = <fs_grp>-idx
    region    = <fs_grp>-region
    category  = <fs_grp>-category
    orders    = <fs_grp>-cnt
    total_qty = lv_qty_sum
    revenue   = lv_rev_sum
  ) TO lt_summary.
ENDLOOP.

cl_demo_output=>begin_section( '1. LOOP AT ... GROUP BY (Chave Composta + GROUP SIZE)' ).
cl_demo_output=>write( data = lt_summary name = 'Totais por Região + Categoria' ).



cl_demo_output=>display( ).
