import 'package:image_picker/image_picker.dart';
import 'package:limlit_new/modules/social/feed/data/models/mydetails_model.dart';

abstract class CreatePostEvent {}

class ContentChanged extends CreatePostEvent {
  final String content;
  final UserDetails? userDetails;
  ContentChanged(this.content,this.userDetails);
}

class LoadUserDetails extends CreatePostEvent {}

class VideoPicked extends CreatePostEvent {
  final XFile file;
  VideoPicked(this.file);
}

class ThumbnailPicked extends CreatePostEvent {
  final XFile file;
  ThumbnailPicked(this.file);
}

class MultipleImagesPicked extends CreatePostEvent {
  final List<XFile> files;
  MultipleImagesPicked(this.files);
}

class ImageRemoved extends CreatePostEvent {
  final int index;
  ImageRemoved(this.index);
}

class VideoRemoved extends CreatePostEvent {}

class ThumbnailRemoved extends CreatePostEvent {}

class ToggleBottomSheet extends CreatePostEvent {
  final bool isOpen;
  ToggleBottomSheet(this.isOpen);
}

class SubmitPost extends CreatePostEvent {}

class PollAttachedChanged extends CreatePostEvent {
  final bool hasPoll;
  PollAttachedChanged(this.hasPoll);
}


class AudienceTypeChanged extends CreatePostEvent {
  final String type;
  AudienceTypeChanged(this.type);
}

class AlbumChanged extends CreatePostEvent {
  final String album;
  AlbumChanged(this.album);
}

class ProductOverlaysChanged extends CreatePostEvent {
  final String overlays;
  ProductOverlaysChanged(this.overlays);
}

class ProductIdChanged extends CreatePostEvent {
  final String id;
  ProductIdChanged(this.id);
}

class VisibilityIdsChanged extends CreatePostEvent {
  final List<String> ids;
  VisibilityIdsChanged(this.ids);
}

class CreateAlbum extends CreatePostEvent {
  final String albumName;
  CreateAlbum(this.albumName);
}

class LoadTrendingHashtags extends CreatePostEvent {}