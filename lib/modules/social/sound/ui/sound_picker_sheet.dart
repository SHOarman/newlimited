import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:limlit_new/modules/social/sound/data/model/sound_model.dart';
import 'package:limlit_new/modules/social/sound/bloc/sound_bloc.dart';
import 'package:limlit_new/modules/social/sound/bloc/sound_event.dart';
import 'package:limlit_new/modules/social/sound/bloc/sound_state.dart';

class MusicPickerSheet extends StatelessWidget {
  final AudioPlayer _audioPlayer = AudioPlayer();
  final ValueNotifier<String?> _currentlyPlayingUrlNotifier = ValueNotifier<String?>(null);

  MusicPickerSheet({super.key});

  void _togglePlay(String url) async {
    try {
      if (_currentlyPlayingUrlNotifier.value == url) {
        await _audioPlayer.stop();
        _currentlyPlayingUrlNotifier.value = null;
      } else {
        await _audioPlayer.stop();
        await _audioPlayer.play(UrlSource(url));
        _currentlyPlayingUrlNotifier.value = url;
      }
    } catch (e) {
      print("Error playing audio: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    try {
      context.read<SoundBloc>().add(FetchAllSounds());
    } catch (_) {}

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12),
            height: 4,
            width: 40,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const Text(
            "Music",
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),

          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              onChanged: (value) =>
                  context.read<SoundBloc>().add(SearchSoundsRequested(value)),
              decoration: InputDecoration(
                hintText: "Search music",
                prefixIcon: const Icon(Icons.search),
                fillColor: Colors.grey[100],
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),

          Expanded(
            child: ValueListenableBuilder<String?>(
              valueListenable: _currentlyPlayingUrlNotifier,
              builder: (context, currentlyPlayingUrl, _) {
                return BlocBuilder<SoundBloc, SoundState>(
                  builder: (context, state) {
                    if (state is SoundLoading) {
                      return const Center(
                        child: CircularProgressIndicator(color: Color(0xfff50083)),
                      );
                    } else if (state is SoundFailure) {
                      return Center(child: Text(state.error));
                    } else if (state is SoundLoaded) {
                      if (state.searchResults.isEmpty) {
                        return const Center(child: Text("No sounds found"));
                      }
                      return ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        children: [
                          if (state.trendingSounds.isNotEmpty) ...[
                            const Text(
                              "Trending",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              height: 120,
                              child: ListView.builder(
                                scrollDirection: Axis.horizontal,
                                itemCount: state.trendingSounds.length,
                                itemBuilder: (context, index) =>
                                    _buildTrendingItem(state.trendingSounds[index], currentlyPlayingUrl),
                              ),
                            ),
                            const SizedBox(height: 20),
                          ],

                          const Text(
                            "For You",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 10),
                          ...state.searchResults
                              .map((sound) => _buildSoundListItem(context, sound, currentlyPlayingUrl))
                              ,
                        ],
                      );
                    }
                    return const SizedBox();
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrendingItem(SoundModel sound, String? currentlyPlayingUrl) {
    return GestureDetector(
      onTap: () => _togglePlay(sound.soundUrl),
      child: Container(
        width: 80,
        margin: const EdgeInsets.only(right: 15),
        child: Column(
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                CircleAvatar(
                  radius: 35,
                  backgroundColor: const Color(0xfffce4ec),
                  child: const Icon(
                    Icons.music_note,
                    color: Color(0xfff50083),
                    size: 28,
                  ),
                ),
                Icon(
                  currentlyPlayingUrl == sound.soundUrl
                      ? Icons.pause
                      : Icons.play_arrow,
                  color: Colors.white,
                  size: 30,
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              sound.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSoundListItem(BuildContext context, SoundModel sound, String? currentlyPlayingUrl) {
    bool isPlaying = currentlyPlayingUrl == sound.soundUrl;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 4),
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Container(
          color: Colors.grey[100],
          child: Image.network(
            sound.soundUrl.isNotEmpty ? sound.soundUrl : 'https://via.placeholder.com/150',
            width: 50,
            height: 50,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) =>
                const Icon(Icons.music_note, size: 30),
          ),
        ),
      ),
      title: Text(
        sound.title,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(sound.singer),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: Icon(
              isPlaying ? Icons.pause_circle_filled : Icons.play_circle_filled,
              size: 30,
              color: const Color(0xfff50083),
            ),
            onPressed: () => _togglePlay(sound.soundUrl),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () {
              _audioPlayer.stop();
              Navigator.pop(context, sound);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xfff50083),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text("Use"),
          ),
        ],
      ),
    );
  }
}
