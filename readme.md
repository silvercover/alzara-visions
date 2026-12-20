# Alzara Vision

**Alzara Vision** is a free, lightweight, Windows-based multimedia toolkit for video, audio, and image processing. It provides a simple graphical interface for common tasks such as merging video and audio files, reducing video size, extracting audio, converting audio and image formats, transcribing audio/video to text offline, resizing images, and removing image metadata. Media processing is powered by FFmpeg, ExifTool, `transcribe.cpp`, and `sherpa-onnx`.

## Features

- **Merge Video** -- Merge multiple MP4 files in a folder into a single video file with natural sort order.
- **Video Size** -- Reduce video file size by adjusting quality, bitrate, and dimensions using H.265 (HEVC) encoding. Includes options for removing audio and reducing background noise.
- **Merge Audio** -- Merge multiple audio files sequentially into MP3, M4A, WAV, FLAC, or OGG with custom ordering and sorting.
- **Extract Audio** -- Extract audio from video files in various formats: MP3, AAC/M4A, WAV, FLAC, OGG, OPUS, or direct copy without re-encoding.
- **Audio Convert** -- Convert audio files between popular formats (MP3, M4A, WAV, FLAC, OGG). Edit ID3 metadata tags (Title, Artist, Genre, etc.) and customize bitrate, sample rate, and audio channels.
- **Audio to Text** -- Offline speech-to-text transcription for audio and video files using two interchangeable engines: `transcribe.cpp` (Whisper GGUF models, defaulting to Persian Whisper Large v3 Turbo, with Vulkan GPU / CPU support) and `sherpa-onnx` (Shenava Koochik v1.5 FastConformer RNNT ONNX models). Includes direct text preview, one-click copy, and TXT/SRT subtitle export.
- **Image Convert** -- Convert images between formats. Supports HEIC, HEIF, PNG, WEBP, BMP, and TIFF as input, with JPG, PNG, and WEBP as output. Single file and batch (folder) modes available.
- **Image Size** -- Resize images by percentage or manual dimensions with aspect ratio lock. Supports multiple scaling algorithms: Fast Bilinear, Bilinear, Bicubic, and Lanczos.
- **Metadata Remover** -- Inspect and strip EXIF, GPS, XMP, and IPTC metadata from single or multiple images using ExifTool, with options to preserve ICC color profiles and orientation.
- **Unicode Support** -- Full support for non-Latin filenames (Persian, Arabic, Chinese, etc.).
- **Real-time Progress** -- Progress bar and status updates during all operations.
- **Cancel Anytime** -- All operations can be cancelled mid-process.

## Screenshots

| Merge Video | Video Size |
|:-----------:|:----------:|
| ![Merge Video](screenshots/merge-video-screenshot.jpg) | ![Video Size](screenshots/video-size-screenshot.jpg) |

| Video Convert | Cut Video |
|:-------------:|:---------:|
| ![Video Convert](screenshots/video-convert-screenshot.jpg) | ![Cut Video](screenshots/cut-video-screenshot.jpg) |

| Merge Audio | Extract Audio |
|:-----------:|:-------------:|
| ![Merge Audio](screenshots/merge-audio-screenshot.jpg) | ![Extract Audio](screenshots/extract-audio-screenshot.jpg) |

| Audio Convert | Audio to Text |
|:-------------:|:-------------:|
| ![Audio Convert](screenshots/audio-convert-screenshot.jpg) | ![Audio to Text](screenshots/audio-to-text-screenshot.jpg) |

| Image Convert | Image Size |
|:-------------:|:----------:|
| ![Image Convert](screenshots/image-convert-screenshot.jpg) | ![Image Size](screenshots/image-size-screenshot.jpg) |

| Metadata Remover | |
|:----------------:|:-:|
| ![Metadata Remover](screenshots/metadata-remover-screenshot.jpg) | |


## Requirements

- Windows 7 or later (Windows 10/11 recommended)
- FFmpeg executable (not included)
- ExifTool (`exiftool.exe` + `exiftool_files` folder, required for Metadata Remover, not included)
- For **Audio to Text** (optional, not included): place the `transcribe\` folder next to the executable containing either:
  - `transcribe-native-windows-x86_64-cpu-vulkan\` (`transcribe.dll` + GGML DLLs) and a `.gguf` model (e.g., `whisper-large-v3-turbo-persian-Q4_K_M.gguf`)
  - and/or `sherpa-onnx\` (`sherpa-onnx-c-api.dll` + ONNX Runtime DLLs) and a Shenava ONNX model folder (e.g., `shenava-koochik-v1.5-rnnt\`)

## Setup

1. Download the latest release of Alzara Vision.
2. Download FFmpeg from the official builds page:
   - https://www.gyan.dev/ffmpeg/builds/
   - Get the **essentials build** (static, release).
   - Extract the archive and locate `ffmpeg.exe` inside the `bin` folder.
3. Place `ffmpeg.exe` in the **same folder** as `Alzara Vision.exe`.
4. Run `Alzara Vision.exe`.

Your folder should look like this:

- AlzaraVision.exe 
- ffmpeg.exe

## Usage

Open the application and select the desired tab:

- **Merge Video** -- Select a folder containing MP4 parts. The files are listed in natural order. Click "Start Merge" to combine them.
- **Video Size** -- Select an MP4 file. Enable quality reduction, dimension reduction, audio removal, or noise reduction as needed. Click "Reduce".
- **Merge Audio** -- Select a folder or multiple audio files, arrange the order, choose output format and bitrate, and click "Start Merge".
- **Extract Audio** -- Select a video file. Choose the output audio format. Click "Extract Audio".
- **Audio Convert** -- Select an audio file. Choose the output format, adjust settings (bitrate, sample rate, channels), and edit ID3 metadata if needed. Click "Convert Audio".
- **Audio to Text** -- Select an audio or video file, choose the transcription engine/model (`transcribe.cpp` GGUF or `sherpa-onnx` Shenava ONNX), select language and device (GPU Vulkan / CPU when applicable), then transcribe. Preview the result directly, copy it to the clipboard, or export as TXT/SRT.
- **Image Convert** -- Choose single file or folder mode. Select input and output format. Click "Convert".
- **Image Size** -- Select an image file. Adjust dimensions using the slider or manual input. Choose a scaling algorithm. Click "Resize".
- **Metadata Remover** -- Select one or more images (or a folder), review detected metadata, choose whether to keep ICC profile/orientation or overwrite originals, and click "Remove Metadata".

## License

This software is provided "AS IS", without warranty of any kind, express or implied. No guarantee of fitness for any purpose is provided. Use at your own risk. This software is free for personal and commercial use.

## Credits

- Created by Hamed Takmil (aka silvercover)
- **FFmpeg** -- Used for video, audio, and image processing. Trademark of Fabrice Bellard. Licensed under the GNU General Public License. https://ffmpeg.org
- **ExifTool** -- Used for image metadata inspection and removal. Created by Phil Harvey. Licensed under the Perl Artistic / GPL license. https://exiftool.org
- **transcribe.cpp** -- Used for offline GGUF speech-to-text transcription (Vulkan GPU / CPU). https://github.com/handy-computer/transcribe.cpp
- **Whisper Large v3 Turbo Persian GGUF** -- Default Persian Whisper GGUF model by givia. https://huggingface.co/givia/whisper-large-v3-turbo-persian-gguf
- **sherpa-onnx** -- Used for offline ONNX speech-to-text transcription (FastConformer RNNT/CTC). https://github.com/k2-fsa/sherpa-onnx
- **Shenava FastConformer (Koochik v1.5 RNNT)** -- Persian speech recognition model supported via `sherpa-onnx`.

---

# Alzara Vision (فارسی)

**Alzara Vision** یک ابزار رایگان، سبک و مبتنی بر ویندوز برای پردازش ویدیو، صدا و تصویر است. این برنامه یک رابط گرافیکی ساده برای کارهای رایج مانند ادغام فایل‌های ویدیویی و صوتی، کاهش حجم ویدیو، استخراج صدا، تبدیل فایل‌های صوتی و تصویری، تبدیل آفلاین صدا و ویدیو به متن، تغییر اندازه تصویر و حذف متادیتای تصاویر فراهم می‌کند. پردازش‌ها توسط FFmpeg، ExifTool، `transcribe.cpp` و `sherpa-onnx` انجام می‌شود.

## ویژگی‌ها

- **ادغام ویدیو** -- ادغام چندین فایل MP4 موجود در یک پوشه به یک فایل ویدیویی واحد با ترتیب طبیعی.
- **کاهش حجم ویدیو** -- کاهش حجم فایل ویدیویی با تنظیم کیفیت، بیت‌ریت و ابعاد با استفاده از کدک H.265 (HEVC). شامل گزینه‌های حذف صدا و کاهش نویز پس‌زمینه.
- **ادغام صدا (Merge Audio)** -- ادغام متوالی چندین فایل صوتی با فرمت‌های MP3، M4A، WAV، FLAC یا OGG با امکان مرتب‌سازی و تغییر ترتیب.
- **استخراج صدا** -- استخراج صدا از فایل‌های ویدیویی در فرمت‌های مختلف: MP3، AAC/M4A، WAV، FLAC، OGG، OPUS یا کپی مستقیم بدون تبدیل مجدد.
- **تبدیل صدا (Audio Convert)** -- تبدیل فایل‌های صوتی بین فرمت‌های رایج (MP3, M4A, WAV, FLAC, OGG). ویرایش برچسب‌های متادیتا (عنوان، هنرمند، ژانر و غیره) و تنظیم سفارشی بیت‌ریت، سمپل‌ریت و کانال‌های صوتی.
- **تبدیل صدا به متن (Audio to Text)** -- تبدیل آفلاین فایل‌های صوتی و ویدیویی به متن و زیرنویس SRT با پشتیبانی از دو موتور: `transcribe.cpp` (مدل‌های Whisper GGUF، پیش‌فرض مدل فارسی Whisper Large v3 Turbo با پشتیبانی از GPU Vulkan و CPU) و `sherpa-onnx` (مدل‌های Shenava Koochik v1.5 FastConformer RNNT با فرمت ONNX). شامل نمایش مستقیم متن، کپی و خروجی TXT/SRT.
- **تبدیل تصویر** -- تبدیل تصاویر بین فرمت‌های مختلف. پشتیبانی از HEIC، HEIF، PNG، WEBP، BMP و TIFF به عنوان ورودی و JPG، PNG و WEBP به عنوان خروجی. حالت تکی و دسته‌ای (پوشه) موجود است.
- **تغییر اندازه تصویر** -- تغییر اندازه تصاویر بر اساس درصد یا ابعاد دستی با قفل نسبت تصویر. پشتیبانی از الگوریتم‌های مختلف: Fast Bilinear، Bilinear، Bicubic و Lanczos.
- **حذف متادیتای تصویر (Metadata Remover)** -- مشاهده پیش‌نمایش و حذف متادیتاهای EXIF، GPS، XMP و IPTC از یک یا چند تصویر با استفاده از ExifTool، همراه با گزینه‌های حفظ پروفایل رنگ (ICC) و جهت تصویر.
- **پشتیبانی از یونیکد** -- پشتیبانی کامل از نام فایل‌های غیرلاتین (فارسی، عربی، چینی و غیره).
- **نوار پیشرفت** -- نمایش نوار پیشرفت و وضعیت در تمام عملیات‌ها.
- **لغو در هر لحظه** -- تمام عملیات‌ها قابل لغو هستند.

## پیش‌نیازها

- ویندوز 7 به بعد (ویندوز 10/11 توصیه می‌شود)
- فایل اجرایی FFmpeg (همراه برنامه نیست)
- ابزار ExifTool شامل `exiftool.exe` و پوشه `exiftool_files` (برای تب Metadata Remover، همراه برنامه نیست)
- برای **تبدیل صدا به متن (Audio to Text)** (اختیاری، همراه برنامه نیست): پوشه `transcribe\` را کنار فایل اجرایی قرار دهید که شامل یکی از این موارد باشد:
  - پوشه `transcribe-native-windows-x86_64-cpu-vulkan\` (`transcribe.dll` و فایل‌های GGML) به همراه یک مدل `.gguf` (مثل `whisper-large-v3-turbo-persian-Q4_K_M.gguf`)
  - و/یا پوشه `sherpa-onnx\` (`sherpa-onnx-c-api.dll` و فایل‌های ONNX Runtime) به همراه پوشه مدل Shenava ONNX (مثل `shenava-koochik-v1.5-rnnt\`)

## راه‌اندازی

1. آخرین نسخه Alzara Vision را دانلود کنید.
2. FFmpeg را از صفحه رسمی دانلود کنید:
   - https://www.gyan.dev/ffmpeg/builds/
   - نسخه **essentials build** (استاتیک، انتشار) را بگیرید.
   - فایل فشرده را باز کنید و فایل `ffmpeg.exe` را از داخل پوشه `bin` پیدا کنید.
3. فایل `ffmpeg.exe` را در **همان پوشه‌ای** که `AlzaraVision.exe` قرار دارد بگذارید.
4. برنامه `AlzaraVision.exe` را اجرا کنید.

پوشه شما باید به این شکل باشد:

- AlzaraVision.exe 
- ffmpeg.exe

## نحوه استفاده

برنامه را باز کنید و تب مورد نظر را انتخاب کنید:

- **ادغام ویدیو** -- پوشه‌ای حاوی قطعات MP4 را انتخاب کنید. فایل‌ها با ترتیب طبیعی لیست می‌شوند. روی "Start Merge" کلیک کنید.
- **کاهش حجم ویدیو** -- یک فایل MP4 انتخاب کنید. کاهش کیفیت، کاهش ابعاد، حذف صدا یا کاهش نویز را فعال کنید. روی "Reduce" کلیک کنید.
- **ادغام صدا** -- یک پوشه یا چند فایل صوتی انتخاب کنید، ترتیب را تنظیم کرده، فرمت و بیت‌ریت را انتخاب کنید و روی "Start Merge" کلیک کنید.
- **استخراج صدا** -- یک فایل ویدیویی انتخاب کنید. فرمت خروجی صوتی را انتخاب کنید. روی "Extract Audio" کلیک کنید.
- **تبدیل صدا** -- یک فایل صوتی انتخاب کنید. فرمت خروجی را انتخاب کرده، تنظیمات (بیت‌ریت، سمپل‌ریت، کانال‌ها) را تغییر دهید و در صورت نیاز متادیتاها را ویرایش کنید. روی "Convert Audio" کلیک کنید.
- **تبدیل صدا به متن** -- یک فایل صوتی یا ویدیویی انتخاب کنید، موتور و مدل مورد نظر (`transcribe.cpp` GGUF یا `sherpa-onnx` Shenava ONNX)، زبان و دستگاه پردازشی (GPU Vulkan یا CPU) را مشخص کرده و تبدیل را شروع کنید. متن خروجی قابل مشاهده مستقیم، کپی در کلیپ‌بورد و ذخیره با فرمت TXT/SRT است.
- **تبدیل تصویر** -- حالت تکی یا پوشه را انتخاب کنید. ورودی و فرمت خروجی را مشخص کنید. روی "Convert" کلیک کنید.
- **تغییر اندازه تصویر** -- یک فایل تصویری انتخاب کنید. ابعاد را با اسلایدر یا ورود دستی تنظیم کنید. الگوریتم مقیاس‌گذاری را انتخاب کنید. روی "Resize" کلیک کنید.
- **حذف متادیتای تصویر** -- یک یا چند تصویر (یا پوشه) انتخاب کنید، متادیتاهای شناسایی‌شده را بررسی کرده و پس از تنظیم گزینه‌ها روی "Remove Metadata" کلیک کنید.

## مجوز

این نرم‌افزار به صورت "همان‌طور که هست" ارائه می‌شود، بدون هیچ‌گونه ضمانت صریح یا ضمنی. هیچ تضمینی برای مناسب بودن برای هدف خاصی ارائه نمی‌شود. استفاده با مسئولیت خود شماست. این نرم‌افزار برای استفاده شخصی و تجاری رایگان است.

## اعتبارها

- ساخته شده توسط حامد تکمیل (با نام مستعار silvercover)
- **FFmpeg** -- برای پردازش ویدیو، صدا و تصویر. علامت تجاری Fabrice Bellard، تحت مجوز عمومی گنو (GPL). https://ffmpeg.org
- **ExifTool** -- برای بررسی و حذف متادیتای تصاویر. ساخته شده توسط Phil Harvey، تحت مجوز Perl Artistic / GPL. https://exiftool.org
- **transcribe.cpp** -- برای تبدیل آفلاین صدا و ویدیو به متن با مدل‌های GGUF (پشتیبانی از Vulkan GPU و CPU). https://github.com/handy-computer/transcribe.cpp
- **Whisper Large v3 Turbo Persian GGUF** -- مدل پیش‌فرض فارسی Whisper GGUF اثر givia. https://huggingface.co/givia/whisper-large-v3-turbo-persian-gguf
- **sherpa-onnx** -- برای تبدیل آفلاین صدا به متن با مدل‌های ONNX (FastConformer RNNT/CTC). https://github.com/k2-fsa/sherpa-onnx
- **Shenava FastConformer (Koochik v1.5 RNNT)** -- مدل تشخیص گفتار فارسی پشتیبانی‌شده از طریق `sherpa-onnx`.
