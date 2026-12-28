import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class SchoolAdminPage extends StatelessWidget {
  const SchoolAdminPage({super.key});

  @override
  Widget build(BuildContext context) {
    const Color primaryColor = Color(0xfff50083);
    const Color cardBg = Color(0xFFFFF5F8);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text(
          "Admin Dashboard",
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 20),
        ),
        centerTitle: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: primaryColor),
        actions: [
          IconButton(
            icon: const Icon(Icons.home_outlined),
            onPressed: () => context.go('/home'),
            tooltip: "Home",
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Welcome Section
            const Text(
              "Welcome, Admin!",
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.black87),
            ),
            const SizedBox(height: 8),
            Text(
              "Manage school groups, verify student accounts, and view classroom engagement metrics.",
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
            const SizedBox(height: 30),

            // Statistics Grid
            GridView.count(
              crossAxisCount: MediaQuery.of(context).size.width > 900 ? 4 : 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 1.5,
              children: [
                _buildStatCard(
                  icon: Icons.school_outlined,
                  title: "Total Students",
                  value: "4,820",
                  trend: "+120 new this term",
                  color: Colors.blue,
                  bg: cardBg,
                ),
                _buildStatCard(
                  icon: Icons.portrait_outlined,
                  title: "Teachers Joined",
                  value: "145",
                  trend: "98% verification rate",
                  color: primaryColor,
                  bg: cardBg,
                ),
                _buildStatCard(
                  icon: Icons.class_outlined,
                  title: "Active Classes",
                  value: "64",
                  trend: "12 groups created today",
                  color: Colors.orange,
                  bg: cardBg,
                ),
                _buildStatCard(
                  icon: Icons.star_outline,
                  title: "Average Engagement",
                  value: "92.4%",
                  trend: "+4.1% from last month",
                  color: Colors.green,
                  bg: cardBg,
                ),
              ],
            ),
            const SizedBox(height: 35),

            // Student Requests Section
            const Text(
              "Student Account Verification Requests",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: primaryColor.withValues(alpha: 0.15)),
              ),
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: 3,
                separatorBuilder: (context, index) => Divider(color: primaryColor.withValues(alpha: 0.1)),
                itemBuilder: (context, index) {
                  final list = [
                    {"name": "Hriday Roy", "class": "Class 10 - Group A", "roll": "Roll: 04", "id": "1"},
                    {"name": "Sneha Sen", "class": "Class 12 - Science", "roll": "Roll: 18", "id": "2"},
                    {"name": "Anik Dey", "class": "Class 9 - Commerce", "roll": "Roll: 25", "id": "3"},
                  ];
                  final item = list[index];
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: primaryColor.withValues(alpha: 0.1),
                      child: const Icon(Icons.verified_user_outlined, color: primaryColor),
                    ),
                    title: Text(
                      item['name']!,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    subtitle: Text(
                      "${item['class']} • ${item['roll']}",
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton(
                          onPressed: () {},
                          child: const Text("Reject", style: TextStyle(color: Colors.red)),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () {},
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryColor,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          ),
                          child: const Text("Approve"),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String title,
    required String value,
    required String trend,
    required Color color,
    required Color bg,
  }) {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: TextStyle(color: Colors.grey[700], fontSize: 13, fontWeight: FontWeight.w500),
              ),
              Icon(icon, color: color, size: 22),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
              const SizedBox(height: 4),
              Text(
                trend,
                style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
