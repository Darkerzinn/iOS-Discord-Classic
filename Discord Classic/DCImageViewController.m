//
//  DCImageViewController.m
//  Discord Classic
//

#import "DCImageViewController.h"

@implementation DCImageViewController

- (void)loadView {
    UIView *root = [[UIView alloc] initWithFrame:[UIScreen mainScreen].bounds];
    root.backgroundColor = [UIColor colorWithRed:24.0/255.0 green:25.0/255.0 blue:28.0/255.0 alpha:1.0];

    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:root.bounds];
    scroll.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    scroll.minimumZoomScale = 1.0;
    scroll.maximumZoomScale = 4.0;
    scroll.delegate = self;
    scroll.showsHorizontalScrollIndicator = NO;
    scroll.showsVerticalScrollIndicator = NO;

    UIImageView *image = [[UIImageView alloc] initWithFrame:scroll.bounds];
    image.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    image.contentMode = UIViewContentModeScaleAspectFit;
    image.userInteractionEnabled = YES;
    [scroll addSubview:image];
    [root addSubview:scroll];

    self.scrollView = scroll;
    self.imageView = image;
    self.view = root;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.navigationItem.title = @"Imagem";
    self.view.backgroundColor = [UIColor colorWithRed:24.0/255.0 green:25.0/255.0 blue:28.0/255.0 alpha:1.0];
    self.imageView.image = self.imageToShow;
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAction
                                                                                            target:self
                                                                                            action:@selector(presentShareSheet:)];
}

- (IBAction)presentShareSheet:(id)sender {
    (void)sender;
    if (!self.imageView.image) return;
    UIActivityViewController *activity = [[UIActivityViewController alloc] initWithActivityItems:@[self.imageView.image]
                                                                           applicationActivities:nil];
    [self presentViewController:activity animated:YES completion:nil];
}

- (UIView *)viewForZoomingInScrollView:(UIScrollView *)scrollView { return self.imageView; }

@end
