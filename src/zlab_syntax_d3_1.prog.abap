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


*----------------------------------------------------------------------*
* 2. GROUP BY ... WITHOUT MEMBERS (only distinct keys and countings)
*----------------------------------------------------------------------*
TYPES:
  BEGIN OF ty_cat_count,
    category  TYPE c LENGTH 10,
    orders    TYPE i,
  END OF ty_cat_count,

  tt_cat_count TYPE STANDARD TABLE OF ty_cat_count WITH EMPTY KEY.

DATA lt_cat_count TYPE tt_cat_count.

LOOP AT lt_sales INTO ls_sale " previously declared on section 1
  GROUP BY (  category  = ls_sale-category
              cnt       = GROUP SIZE )
  ASCENDING
  WITHOUT MEMBERS             " does not the member data
  INTO DATA(ls_grp_cat).

  APPEND VALUE #(
    category  = ls_grp_cat-category
    orders    = ls_grp_cat-cnt
  ) TO lt_cat_count.
ENDLOOP.

cl_demo_output=>begin_section( '2. GROUP BY ... WITHOUT MEMBERS' ).
cl_demo_output=>write( data = lt_cat_count name = 'Contagem por Categoria (sem alocar membros)' ).


*----------------------------------------------------------------------*
* 3. REDUCE #( INIT ... FOR ... NEXT ... )
*----------------------------------------------------------------------*
DATA lv_total_rev TYPE ty_amount.

lv_total_rev = REDUCE #(
  INIT lv_sum TYPE ty_amount                        " declares & initializes an acumulating variable
  FOR ls_r IN lt_sales                              " previously declared on section 1
    WHERE ( region = 'PT' )
  NEXT lv_sum = lv_sum + ( ls_r-price * ls_r-qty )  " excution on each iteration
).

DATA(lv_max_pt) = REDUCE ty_amount(
  INIT lv_max TYPE ty_amount
  FOR ls_r IN lt_sales
    WHERE ( region = 'PT' )
  NEXT lv_max = COND #( WHEN ls_r-price > lv_max THEN ls_r-price ELSE lv_max )
).

TYPES:
  BEGIN OF ty_kpi,
    orders  TYPE i,
    units   TYPE i,
    revenue TYPE ty_amount,
  END OF ty_kpi.

DATA(ls_pt_kpi) = REDUCE ty_kpi(
  INIT ls_acc TYPE ty_kpi
  FOR ls_r IN lt_sales
    WHERE ( region = 'PT' )
  NEXT  ls_acc-orders   = ls_acc-orders + 1
        ls_acc-units    = ls_acc-units + ls_r-qty
        ls_acc-revenue  = ls_acc-revenue + ( ls_r-price * ls_r-qty )
).

cl_demo_output=>begin_section( '3. REDUCE (Escalar, COND e Estrutura)' ).
cl_demo_output=>write( data = lv_total_rev name = 'Faturação total (REDUCE #)' ).
cl_demo_output=>write( data = lv_max_pt    name = 'Preço unitário máximo em PT (REDUCE + COND)' ).
cl_demo_output=>write( data = ls_pt_kpi    name = 'Múltiplos KPIs numa estrutura' ).


*----------------------------------------------------------------------*
* 4. FOR GROUPS ... IN GROUP + REDUCE (100% Functional Aggregation)
*----------------------------------------------------------------------*
DATA(lt_func_summary) = VALUE tt_summary(
  FOR GROUPS ls_g OF ls_s IN lt_sales
  GROUP BY  ( region    = ls_s-region
              category  = ls_s-category
              cnt       = GROUP SIZE
              idx       = GROUP INDEX )
  ASCENDING (
    group_idx = ls_g-idx
    region    = ls_g-region
    category  = ls_g-category
    orders    = ls_g-cnt
    total_qty = REDUCE #(
                  INIT q = 0
                  FOR ls_m IN GROUP ls_g
                  NEXT q = q + ls_m-qty )
    revenue   = REDUCE #(
                  INIT r TYPE ty_amount
                  FOR ls_m IN GROUP ls_g
                  NEXT r = r + ( ls_m-qty * ls_m-price ) ) )
).

cl_demo_output=>begin_section( '4. FOR GROUPS + REDUCE (Funcional)' ).
cl_demo_output=>write( data = lt_func_summary name = 'Mesmo resultado da Secção 1 numa única expressão' ).
cl_demo_output=>display( ).
