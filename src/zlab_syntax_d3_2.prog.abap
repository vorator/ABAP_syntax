*&---------------------------------------------------------------------*
*& Report ZLAB_SYNTAX_D3_2
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
REPORT ZLAB_SYNTAX_D3_2.

*----------------------------------------------------------------------*
* 1. Define Master-Detail Table Types and MESH Structure
*----------------------------------------------------------------------*

TYPES:
  ty_amount TYPE p LENGTH 8 DECIMALS 2,

  BEGIN OF ty_customer,
    cust_id TYPE n LENGTH 6,
    name    TYPE string,
    country TYPE c LENGTH 2,
    END OF ty_customer,

  tt_customers TYPE HASHED TABLE OF ty_customer WITH UNIQUE KEY cust_id,

  BEGIN OF ty_order,
    order_id  TYPE n LENGTH 6,
    cust_id   TYPE n LENGTH 6,
    status    TYPE c LENGTH 1,
    END OF ty_order,

  tt_orders TYPE SORTED TABLE OF ty_order
    WITH UNIQUE KEY order_id
    WITH NON-UNIQUE SORTED KEY by_cust COMPONENTS cust_id status,

  tt_orders_std TYPE STANDARD TABLE OF ty_order WITH EMPTY KEY,

  BEGIN OF ty_item,
    order_id  TYPE n LENGTH 6,
    item_no   TYPE n LENGTH 3,
    product   TYPE string,
    amount    TYPE ty_amount,
    END OF ty_item,

  tt_items TYPE SORTED TABLE OF ty_item WITH UNIQUE KEY order_id item_no,

  tt_items_std TYPE STANDARD TABLE OF ty_item WITH EMPTY KEY.

" MESH links internal tables in memory via logical associations
TYPES:
  BEGIN OF MESH ty_sales_mesh,
    customers TYPE tt_customers
      ASSOCIATION _orders TO orders ON cust_id = cust_id USING KEY by_cust,
    orders TYPE tt_orders
      ASSOCIATION _items  TO items  ON order_id = order_id,
    items TYPE tt_items
      ASSOCIATION _order  TO orders ON order_id = order_id,
    END OF MESH ty_sales_mesh.

DATA(ls_mesh) = VALUE ty_sales_mesh(
  customers = VALUE #(
    ( cust_id = '10' name = 'Acme Tech'    country = 'PT' )
    ( cust_id = '20' name = 'Iberia Cloud' country = 'ES' )
  )
  orders = VALUE #(
    ( order_id = '5001' cust_id = '10' status = 'R' )
    ( order_id = '5002' cust_id = '10' status = 'N' )
    ( order_id = '5003' cust_id = '20' status = 'R' )
  )
  items = VALUE #(
    ( order_id = '5001' item_no = '10' product = 'Rack Server' amount = '2000.00' )
    ( order_id = '5001' item_no = '20' product = 'Switch 24P'  amount = '350.00'  )
    ( order_id = '5002' item_no = '10' product = 'NVMe Array'  amount = '900.00'  )
    ( order_id = '5003' item_no = '10' product = 'Core Router' amount = '1200.00' )
  )
).

*----------------------------------------------------------------------*
* 2. Forward Navigation (1-to-N) and Chained Paths (2 Hops)
*----------------------------------------------------------------------*
DATA(ls_cust_10) = ls_mesh-customers[ cust_id = '10' ]. " assigns the customer

" 1-hoop LOOP: Customer -> Orders (uses by_cust secondary sorted key)
DATA lt_cust10_orders TYPE tt_orders_std.
LOOP AT ls_mesh-customers\_orders[ ls_cust_10 ] ASSIGNING FIELD-SYMBOL(<fs_ord>).
  APPEND <fs_ord> TO lt_cust10_orders.
ENDLOOP.

" 2-hoop chained path: Customer -> Released Order (WHERE) -> Items - single expression
DATA(lt_released_items) = VALUE tt_items_std(
  FOR <fs_it> IN ls_mesh-customers\_orders[ ls_cust_10 WHERE status = 'R' ]\_items[ ]
  ( <fs_it> )
).

" Combine MESH path with REDUCE to sum
DATA(lv_released_total) = REDUCE ty_amount(
  INIT lv_sum TYPE ty_amount
  FOR <fs_i> IN ls_mesh-customers\_orders[ ls_cust_10 WHERE status = 'R' ]\_items[ ]
  NEXT lv_sum = lv_sum + <fs_i>-amount
).

cl_demo_output=>begin_section( '1. Forward & Chained MESH Navigation' ).
cl_demo_output=>write( data = lt_cust10_orders  name = 'Customer 10 -> All Orders (1 hop)' ).
cl_demo_output=>write( data = lt_released_items name = 'Customer 10 -> Released Orders -> Items (2 hops)' ).
cl_demo_output=>write( data = lv_released_total name = 'Customer 10 -> Released Revenue (MESH + REDUCE)' ).


*----------------------------------------------------------------------*
* 3. Reverse Navigation, Inverse Association (\^) and Safe Lookups
*----------------------------------------------------------------------*
DATA(ls_item) = ls_mesh-items[ order_id = '5003' item_no = '10' ].

" explicit association (_order) + Inverse association (\^_orders~customers)
DATA(ls_parent_ord) = ls_mesh-items\_order[ ls_item ].
" \^ - traverses an existing association backwards without declaring _customer
DATA(lv_owner_name) = ls_mesh-items\_order[ ls_item ]\^_orders~customers[ ]-name.

" safe check without triggering 'CX_SY_ITAB_LINE_NOT_FOUND'
DATA(lv_has_cancelled) = xsdbool(
  line_exists( ls_mesh-customers\_orders[ ls_cust_10 status = 'C' ] )
).

DATA(ls_cancelled_ord) = VALUE ty_order(
  ls_mesh-customers\_orders[ ls_cust_10 status = 'C' ] OPTIONAL
).

cl_demo_output=>begin_section( '2. Reverse Navigation, Inverse (\^) & Safe Lookups' ).
cl_demo_output=>write( data = ls_parent_ord    name = 'Item 5003/010 -> Parent Order (_order)' ).
cl_demo_output=>write( data = lv_owner_name    name = 'Item 5003/010 -> Customer Name (\^_orders~customers)' ).
cl_demo_output=>write( data = lv_has_cancelled name = 'Customer 10 has Cancelled Orders? (line_exists)' ).
cl_demo_output=>write( data = ls_cancelled_ord name = 'Cancelled Order Lookup (OPTIONAL -> empty)' ).
cl_demo_output=>display( ).
