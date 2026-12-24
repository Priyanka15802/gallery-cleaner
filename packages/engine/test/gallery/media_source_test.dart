import 'package:contracts/contracts.dart';
import 'package:engine/src/gallery/media_source.dart';
import 'package:flutter_test/flutter_test.dart';

const Map<MediaSource, List<String>> _paths = <MediaSource, List<String>>{
  MediaSource.whatsapp: <String>[
    'Android/media/com.whatsapp/WhatsApp/Media/WhatsApp Images/IMG-20261223-WA0001.jpg',
    'Android/media/com.whatsapp/WhatsApp/Media/WhatsApp Images/Sent/IMG-20261223-WA0002.jpg',
    'Android/media/com.whatsapp/WhatsApp/accounts/1001/Media/WhatsApp Images/IMG-20261223-WA0003.jpg',
    'Android/media/com.whatsapp/WhatsApp/Media/WhatsApp Documents/Screenshot_20261223-101530.png',
    'WhatsApp/Media/WhatsApp Images/IMG-20190114-WA0007.jpg',
    'WhatsApp/Media/WhatsApp Animated Gifs/holi.gif',
    'Old phone/WhatsApp Images/diwali.jpg',
    'Android/media/com.gbwhatsapp/GBWhatsApp/Media/GBWhatsApp Images/IMG-20261223-WA0004.jpg',
    'Pictures/IMG-20241031-WA0012.jpeg',
    'DCIM/Camera/IMG-20241031-WA0013.jpg',
    'Download/IMG-20241031-WA0014(1).jpg',
    'Download/WhatsApp Image 2026-12-23 at 10.15.30 AM.jpeg',
    'IMG-20241031-WA0015.jpg',
  ],
  MediaSource.whatsappBusiness: <String>[
    'Android/media/com.whatsapp.w4b/WhatsApp Business/Media/WhatsApp Business Images/IMG-20261223-WA0001.jpg',
    'WhatsApp Business/Media/WhatsApp Business Images/IMG-20200101-WA0001.jpg',
    'Backup/WhatsApp Business Images/price list.jpg',
  ],
  MediaSource.telegram: <String>[
    'Pictures/Telegram/IMG_20261223_101530_123.jpg',
    'Telegram/Telegram Images/5312486_121212.jpg',
    'Android/media/org.telegram.messenger/Telegram/Telegram Images/1_5.jpg',
    'Android/media/org.telegram.messenger.web/files/1_6.jpg',
    'Download/Telegram/notes.png',
  ],
  MediaSource.instagram: <String>[
    'Pictures/Instagram/IMG_20261223_101530_321.jpg',
    'Android/media/com.instagram.android/story.jpg',
    'DCIM/Instagram/reel.jpg',
  ],
  MediaSource.screenshot: <String>[
    'Pictures/Screenshots/Screenshot_20261223-101530.png',
    'DCIM/Screenshots/Screenshot_20261223_101530_WhatsApp.jpg',
    'DCIM/Screenshots/Screenshot_2026-12-23-10-15-30-123_com.whatsapp.jpg',
    'Pictures/Screenshots/edited.png',
    'Download/Screenshot 2026-12-23 101530.png',
  ],
  MediaSource.camera: <String>[
    'DCIM/Camera/IMG_20261223_101530.jpg',
    'DCIM/Camera/PXL_20261223_044530123.jpg',
    'DCIM/Camera/20261223_101530.jpg',
    'DCIM/Camera/20261223_101530/20261223_101530_001.jpg',
    'DCIM/100ANDRO/DSC_0001.JPG',
    'DCIM/100MEDIA/IMAG0001.jpg',
    'DCIM/IMG_0001.jpg',
    'Old phone/dcim/camera/IMG_20190114_101530.jpg',
  ],
  MediaSource.download: <String>[
    'Download/image.png',
    'Download/Bills/electricity.jpg',
    'Downloads/ticket.jpg',
  ],
  MediaSource.other: <String>[
    'Pictures/IMG_20261223_101530.jpg',
    'Pictures/Our WhatsApp group trip/beach.jpg',
    'Pictures/Screenshot ideas.png',
    'DCIM/Facebook/FB_IMG_1766463330000.jpg',
    'DCIM/Snapchat/Snapchat-123456.jpg',
    'Pictures/PicsArt/12-23-10.15.30.jpg',
    'whatsapp.png',
    'IMG-20261223-WAX.jpg',
  ],
};

void main() {
  _paths.forEach((source, paths) {
    group(source.name, () {
      for (final path in paths) {
        test(path, () {
          final cut = path.lastIndexOf('/') + 1;
          expect(
            mediaSourceOf(
              folder: path.substring(0, cut),
              name: path.substring(cut),
            ),
            source,
          );
        });
      }
    });
  });

  test('an image with neither folder nor name is "other"', () {
    expect(mediaSourceOf(folder: '', name: ''), MediaSource.other);
  });
}
