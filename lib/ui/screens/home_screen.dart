import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/portfolio_provider.dart';
import 'market_overview_screen.dart';
import 'watchlist_screen.dart';
import 'portfolio_screen.dart';
import 'order_history_screen.dart';

final RouteObserver<ModalRoute<void>> appRouteObserver = RouteObserver<ModalRoute<void>>();

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> with RouteAware {
  int _currentIndex = 0;
  ModalRoute<void>? _route;

  final List<Widget> _screens = const [
    MarketOverviewScreen(),
    WatchlistScreen(),
    PortfolioScreen(),
    OrderHistoryScreen(),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null && route != _route) {
      if (_route != null) {
        appRouteObserver.unsubscribe(this);
      }
      _route = route;
      appRouteObserver.subscribe(this, route);
    }
  }

  @override
  void dispose() {
    appRouteObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  void didPopNext() {
    if (_currentIndex == 2) {
      ref.read(unseenPortfolioCountProvider.notifier).clear();
    }
  }

  void _onDestinationSelected(int index) {
    if (index == 2) {
      ref.read(unseenPortfolioCountProvider.notifier).clear();
    }
    setState(() {
      _currentIndex = index;
    });
  }

  Widget _buildPortfolioIcon(int unseenPortfolioCount, {required bool selected}) {
    return Badge(
      isLabelVisible: unseenPortfolioCount > 0,
      label: Text('$unseenPortfolioCount'),
      backgroundColor: const Color(0xFF16A34A),
      textColor: Colors.white,
      child: Icon(selected ? Icons.pie_chart_rounded : Icons.pie_chart_outline_rounded),
    );
  }

  @override
  Widget build(BuildContext context) {
    final unseenPortfolioCount = ref.watch(unseenPortfolioCountProvider);
    final isWide = MediaQuery.sizeOf(context).width >= 600;
    const accent = Color(0xFF2563EB);
    const muted = Color(0xFF64748B);

    if (isWide) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: Row(
          children: [
            NavigationRail(
              backgroundColor: Colors.white,
              selectedIndex: _currentIndex,
              onDestinationSelected: _onDestinationSelected,
              labelType: NavigationRailLabelType.all,
              indicatorColor: accent.withValues(alpha: 0.1),
              selectedIconTheme: const IconThemeData(color: accent, size: 22),
              unselectedIconTheme: const IconThemeData(color: muted, size: 22),
              selectedLabelTextStyle: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 11,
                color: accent,
                letterSpacing: 0.1,
              ),
              unselectedLabelTextStyle: const TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 11,
                color: muted,
                letterSpacing: 0.1,
              ),
              destinations: [
                const NavigationRailDestination(
                  icon: Icon(Icons.show_chart_rounded),
                  selectedIcon: Icon(Icons.show_chart_rounded),
                  label: Text('Market'),
                ),
                const NavigationRailDestination(
                  icon: Icon(Icons.bookmark_border_rounded),
                  selectedIcon: Icon(Icons.bookmark_rounded),
                  label: Text('Watchlists'),
                ),
                NavigationRailDestination(
                  icon: _buildPortfolioIcon(unseenPortfolioCount, selected: false),
                  selectedIcon: _buildPortfolioIcon(unseenPortfolioCount, selected: true),
                  label: const Text('Portfolio'),
                ),
                const NavigationRailDestination(
                  icon: Icon(Icons.receipt_long_outlined),
                  selectedIcon: Icon(Icons.receipt_long_rounded),
                  label: Text('Orders'),
                ),
              ],
            ),
            const VerticalDivider(width: 1, thickness: 1, color: Color(0xFFECEEF2)),
            Expanded(child: _screens[_currentIndex]),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: _screens[_currentIndex],
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(color: Color(0xFFECEEF2), width: 1),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: _onDestinationSelected,
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.show_chart_rounded),
              selectedIcon: Icon(Icons.show_chart_rounded),
              label: 'Market',
            ),
            const NavigationDestination(
              icon: Icon(Icons.bookmark_border_rounded),
              selectedIcon: Icon(Icons.bookmark_rounded),
              label: 'Watchlists',
            ),
            NavigationDestination(
              icon: _buildPortfolioIcon(unseenPortfolioCount, selected: false),
              selectedIcon: _buildPortfolioIcon(unseenPortfolioCount, selected: true),
              label: 'Portfolio',
            ),
            const NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long_rounded),
              label: 'Orders',
            ),
          ],
        ),
      ),
    );
  }
}
