import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/responsive.dart';

enum _OrderDateFilter { all, today, week, month }

class AdminOrdersScreen extends StatefulWidget {
  final Map<String, dynamic> strings;
  const AdminOrdersScreen({super.key, required this.strings});

  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
  static const int _pageSize = 20;
  String _search = '';
  String? _statusFilter;
  _OrderDateFilter _dateFilter = _OrderDateFilter.all;
  final ScrollController _scrollController = ScrollController();
  bool _isLoadingMore = false;
  int _visibleCount = 0;

  @override
  void initState() {
    super.initState();
    _visibleCount = _pageSize;
    _scrollController.addListener(_handleScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final orders = state.orders;
    final strings = widget.strings;

    final filtered = orders.where((order) {
      if (_statusFilter != null && _statusFilter!.isNotEmpty) {
        if (order.status != _statusFilter) return false;
      }
      if (_search.trim().isNotEmpty) {
        final q = _search.trim().toLowerCase();
        if (!order.id.toLowerCase().contains(q)) return false;
      }
      if (_dateFilter != _OrderDateFilter.all) {
        final created = DateTime.fromMillisecondsSinceEpoch(order.createdAt);
        final now = DateTime.now();
        DateTime threshold;
        switch (_dateFilter) {
          case _OrderDateFilter.today:
            threshold = now.subtract(const Duration(days: 1));
            break;
          case _OrderDateFilter.week:
            threshold = now.subtract(const Duration(days: 7));
            break;
          case _OrderDateFilter.month:
            threshold = now.subtract(const Duration(days: 30));
            break;
          case _OrderDateFilter.all:
            threshold = DateTime.fromMillisecondsSinceEpoch(0);
        }
        if (!created.isAfter(threshold)) return false;
      }
      return true;
    }).toList();
    _syncVisibleCount(filtered.length);
    final visibleOrders = filtered.take(_visibleCount).toList();
    final showLoader = _isLoadingMore && visibleOrders.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                strings['orders'] as String? ?? 'Orders',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: KetoTheme.primary,
                    ),
              ),
            ),
            if (state.ordersLoading)
              SizedBox(
                width: context.rSize(18),
                height: context.rSize(18),
                child: const CircularProgressIndicator(strokeWidth: 2),
              ),
            IconButton(
              onPressed: state.refreshOrders,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        SizedBox(height: context.rSize(12)),
        TextField(
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            hintText:
                strings['searchOrders'] as String? ?? 'Search by order ID...',
          ),
          onChanged: (value) {
            setState(() {
              _search = value;
              _resetPagination();
            });
          },
        ),
        SizedBox(height: context.rSize(8)),
        Wrap(
          spacing: context.rSize(8),
          runSpacing: context.rSize(4),
          children: [
            DropdownButton<String?>(
              value: _statusFilter,
              hint: const Text('All statuses'),
              onChanged: (value) {
                setState(() {
                  _statusFilter = value;
                  _resetPagination();
                });
              },
              items: const [
                DropdownMenuItem<String?>(
                  value: null,
                  child: Text('All statuses'),
                ),
                DropdownMenuItem<String?>(
                  value: 'new',
                  child: Text('New'),
                ),
                DropdownMenuItem<String?>(
                  value: 'preparing',
                  child: Text('Preparing'),
                ),
                DropdownMenuItem<String?>(
                  value: 'ready',
                  child: Text('Ready'),
                ),
                DropdownMenuItem<String?>(
                  value: 'completed',
                  child: Text('Completed'),
                ),
                DropdownMenuItem<String?>(
                  value: 'cancelled',
                  child: Text('Cancelled'),
                ),
              ],
            ),
            DropdownButton<_OrderDateFilter>(
              value: _dateFilter,
              onChanged: (value) {
                if (value == null) return;
                setState(() {
                  _dateFilter = value;
                  _resetPagination();
                });
              },
              items: [
                const DropdownMenuItem(
                  value: _OrderDateFilter.all,
                  child: Text('All dates'),
                ),
                const DropdownMenuItem(
                  value: _OrderDateFilter.today,
                  child: Text('Today'),
                ),
                const DropdownMenuItem(
                  value: _OrderDateFilter.week,
                  child: Text('Last 7 days'),
                ),
                const DropdownMenuItem(
                  value: _OrderDateFilter.month,
                  child: Text('Last 30 days'),
                ),
              ],
            ),
            if (_search.isNotEmpty || _statusFilter != null || _dateFilter != _OrderDateFilter.all)
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    _search = '';
                    _statusFilter = null;
                    _dateFilter = _OrderDateFilter.all;
                    _resetPagination();
                  });
                },
                icon: const Icon(Icons.clear),
                label: const Text('Clear filters'),
              ),
          ],
        ),
        SizedBox(height: context.rSize(8)),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Text(
                    'No orders found',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                )
              : RefreshIndicator(
                  onRefresh: state.refreshOrders,
                  child: ListView.builder(
                    controller: _scrollController,
                    itemCount: visibleOrders.length + (showLoader ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (showLoader && index == visibleOrders.length) {
                        return Padding(
                          padding: EdgeInsets.symmetric(
                            vertical: context.rSize(12),
                          ),
                          child: const Center(
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        );
                      }
                      return _buildOrderCard(
                        context,
                        state,
                        visibleOrders[index],
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }

  void _handleScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 240) {
      _loadMore();
    }
  }

  void _resetPagination() {
    _visibleCount = _pageSize;
    _isLoadingMore = false;
  }

  void _syncVisibleCount(int totalCount) {
    if (totalCount == 0) {
      _visibleCount = 0;
      _isLoadingMore = false;
      return;
    }
    if (_visibleCount == 0) {
      _visibleCount = totalCount < _pageSize ? totalCount : _pageSize;
    } else if (_visibleCount > totalCount) {
      _visibleCount = totalCount;
      _isLoadingMore = false;
    }
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore) return;
    final totalCount = context.read<AppState>().orders.where((order) {
      if (_statusFilter != null && _statusFilter!.isNotEmpty) {
        if (order.status != _statusFilter) return false;
      }
      if (_search.trim().isNotEmpty) {
        final q = _search.trim().toLowerCase();
        if (!order.id.toLowerCase().contains(q)) return false;
      }
      if (_dateFilter != _OrderDateFilter.all) {
        final created = DateTime.fromMillisecondsSinceEpoch(order.createdAt);
        final now = DateTime.now();
        DateTime threshold;
        switch (_dateFilter) {
          case _OrderDateFilter.today:
            threshold = now.subtract(const Duration(days: 1));
            break;
          case _OrderDateFilter.week:
            threshold = now.subtract(const Duration(days: 7));
            break;
          case _OrderDateFilter.month:
            threshold = now.subtract(const Duration(days: 30));
            break;
          case _OrderDateFilter.all:
            threshold = DateTime.fromMillisecondsSinceEpoch(0);
        }
        if (!created.isAfter(threshold)) return false;
      }
      return true;
    }).length;
    if (_visibleCount >= totalCount) return;
    setState(() => _isLoadingMore = true);
    await Future<void>.delayed(const Duration(milliseconds: 180));
    if (!mounted) return;
    setState(() {
      final next = _visibleCount + _pageSize;
      _visibleCount = next > totalCount ? totalCount : next;
      _isLoadingMore = false;
    });
  }

  Widget _buildOrderCard(BuildContext context, AppState state, Order order) {
    final orderId = order.id.isEmpty
        ? 'local'
        : (order.id.length > 8 ? order.id.substring(order.id.length - 8) : order.id);
    final statusLabel = _statusLabel(order.status);
    final statusColor = _statusColor(order.status);
    final totalLabel =
        widget.strings['total'] as String? ?? 'Total:';
    final currency =
        widget.strings['currency'] as String? ?? 'IQD';

    return Card(
      margin: EdgeInsets.only(bottom: context.rSize(12)),
      child: Padding(
        padding: EdgeInsets.all(context.rSize(16)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: context.rSize(8),
              runSpacing: context.rSize(6),
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '#$orderId',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                if (order.isLocal)
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: context.rSize(8),
                      vertical: context.rSize(4),
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Local',
                      style: TextStyle(
                        color: Colors.orange.shade800,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                    ),
                  ),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: context.rSize(10),
                    vertical: context.rSize(6),
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    statusLabel,
                    style: TextStyle(
                      color: statusColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (status) => state.updateOrderStatus(order, status),
                  itemBuilder: (context) {
                    return _statusOptions
                        .map(
                          (status) => PopupMenuItem(
                            value: status,
                            child: Text(_statusLabel(status)),
                          ),
                        )
                        .toList();
                  },
                  icon: const Icon(Icons.more_vert),
                ),
              ],
            ),
            SizedBox(height: context.rSize(6)),
            Text(
              state.formatOrderTime(order.createdAt),
              style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
            ),
            SizedBox(height: context.rSize(12)),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: order.items.map((line) {
                return Padding(
                  padding: EdgeInsets.only(bottom: context.rSize(4)),
                  child: Text(
                    '${line.quantity}x ${_itemLabel(state, line)}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                );
              }).toList(),
            ),
            SizedBox(height: context.rSize(12)),
            Text(
              '$totalLabel ${state.formatCurrency(order.total)} $currency',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }

  String _itemLabel(AppState state, OrderLine line) {
    for (final item in state.items) {
      if (item.id == line.itemId) {
        return item.name(state.language);
      }
    }
    return 'Item ${line.itemId}';
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'new':
        return 'New';
      case 'preparing':
        return 'Preparing';
      case 'ready':
        return 'Ready';
      case 'completed':
        return 'Completed';
      case 'cancelled':
        return 'Cancelled';
      default:
        if (status.isEmpty) return 'Unknown';
        return '${status[0].toUpperCase()}${status.substring(1)}';
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'new':
        return Colors.blue;
      case 'preparing':
        return Colors.orange;
      case 'ready':
        return Colors.purple;
      case 'completed':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  static const List<String> _statusOptions = [
    'new',
    'preparing',
    'ready',
    'completed',
    'cancelled',
  ];
}
