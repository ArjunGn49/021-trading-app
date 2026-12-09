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

  @override
  Widget build(BuildContext context) {
    final unseenPortfolioCount = ref.watch(unseenPortfolioCountProvider);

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
          onDestinationSelected: (index) {
            if (index == 2) {
              ref.read(unseenPortfolioCountProvider.notifier).clear();
            }
            setState(() {
              _currentIndex = index;
            });
          },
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
              icon: Badge(
                isLabelVisible: unseenPortfolioCount > 0,
                label: Text('$unseenPortfolioCount'),
                backgroundColor: const Color(0xFF16A34A),
                textColor: Colors.white,
                child: const Icon(Icons.pie_chart_outline_rounded),
              ),
              selectedIcon: Badge(
                isLabelVisible: unseenPortfolioCount > 0,
                label: Text('$unseenPortfolioCount'),
                backgroundColor: const Color(0xFF16A34A),
                textColor: Colors.white,
                child: const Icon(Icons.pie_chart_rounded),
              ),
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
