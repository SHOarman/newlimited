import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:go_router/go_router.dart';
import 'package:limlit_new/modules/social/feed/ui/feed_page.dart';
import 'package:limlit_new/modules/social/feed/ui/reels_page.dart';
import 'package:limlit_new/modules/settings/menu/ui/menue_v2_page.dart';

class AppShellMobile extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTabSelected;

  const AppShellMobile({
    super.key,
    required this.currentIndex,
    required this.onTabSelected,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final Color primaryColor = const Color(0xfff50083);
    final Color unselectedColor = isDarkMode ? Colors.white70 : Colors.black;
    final Color navBarBackgroundColor = isDarkMode
        ? const Color(0xFF1F2937)
        : const Color(0xFFFFF5F8);
    final Color iconColor = isDarkMode ? Colors.white70 : Colors.black;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFFFF7F9),
            Color(0xFFFFE5F0),
          ],
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: currentIndex == 1
            ? null
            : AppBar(
                automaticallyImplyLeading: false,
                backgroundColor: Colors.transparent,
                surfaceTintColor: Colors.transparent,
                systemOverlayStyle: isDarkMode
                    ? SystemUiOverlayStyle.light
                    : SystemUiOverlayStyle.dark,
                elevation: 0,
                centerTitle: false,
                title: Padding(
                  padding: const EdgeInsets.only(left: 4.0),
                  child: Image.asset('assets/images/Logo.png', height: 42),
                ),
                actions: [
                  IconButton(
                    icon: Icon(Icons.search_sharp, color: iconColor, size: 26),
                    onPressed: () {},
                  ),
                  IconButton(
                    icon: SizedBox(
                      height: 24,
                      width: 24,
                      child: Image(
                        image: const AssetImage("assets/icons/Addfriend.png"),
                        color: iconColor,
                      ),
                    ),
                    onPressed: () {
                      context.push('/friends');
                    },
                  ),
                  IconButton(
                    icon: SizedBox(
                      height: 24,
                      width: 24,
                      child: Image(
                        image: const AssetImage("assets/images/MSG.png"),
                        color: iconColor,
                      ),
                    ),
                    onPressed: () {
                      Fluttertoast.showToast(msg: "Messaging will be added soon!");
                    },
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 12.0, top: 0.0),
                    child: Stack(
                      alignment: Alignment.topRight,
                      children: [
                        IconButton(
                          icon: SizedBox(
                            height: 24,
                            width: 24,
                            child: Image(
                              image: const AssetImage("assets/icons/notification.png"),
                              color: iconColor,
                            ),
                          ),
                          onPressed: () {
                            Fluttertoast.showToast(
                              msg: "Notifications will be added soon!",
                            );
                          },
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                        Container(
                          margin: const EdgeInsets.only(top: 4, right: 4),
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: primaryColor,
                            shape: BoxShape.circle,
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 18,
                            minHeight: 18,
                          ),
                          child: const Text(
                            '4',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
        body: IndexedStack(
          index: currentIndex,
          children: [
            const FeedPage(),
            ReelsPage(isActive: currentIndex == 1),
            const Placeholder(),
            const Placeholder(),
            const Placeholder(),
             MenuPageV2(),
          ],
        ),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: currentIndex,
          onTap: onTabSelected,
          type: BottomNavigationBarType.fixed,
          backgroundColor: navBarBackgroundColor,
          selectedItemColor: primaryColor,
          unselectedItemColor: unselectedColor,
          showUnselectedLabels: true,
          selectedLabelStyle: const TextStyle(
            fontSize: 8,
            fontWeight: FontWeight.bold,
          ),
          unselectedLabelStyle: const TextStyle(fontSize: 8),
          items: [
            BottomNavigationBarItem(
              icon: _buildIcon("assets/images/Home.png", 0, primaryColor, unselectedColor),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: _buildIcon("assets/icons/Video.png", 1, primaryColor, unselectedColor),
              label: 'Reels',
            ),
            BottomNavigationBarItem(
              icon: _buildIcon("assets/images/shop.png", 2, primaryColor, unselectedColor),
              label: 'Shop',
            ),
            BottomNavigationBarItem(
              icon: _buildIcon("assets/icons/cart.png", 3, primaryColor, unselectedColor, width: 22),
              label: 'Cart',
            ),
            BottomNavigationBarItem(
              icon: _buildIcon("assets/icons/Aias.png", 4, primaryColor, unselectedColor),
              label: 'AI Assistant',
            ),
            BottomNavigationBarItem(
              icon: Icon(
                Icons.menu,
                size: 26,
                color: currentIndex == 5 ? primaryColor : unselectedColor,
              ),
              label: 'Menu',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIcon(String assetPath, int itemIndex, Color primaryColor, Color unselectedColor, {double width = 26}) {
    return Image.asset(
      assetPath,
      width: width,
      height: 26,
      color: currentIndex == itemIndex ? primaryColor : unselectedColor,
    );
  }
}
