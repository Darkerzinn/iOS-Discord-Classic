//
//  DCViewController.m
//  Discord Classic
//
//  Created by Julian Triveri on 3/4/18.
//  Copyright (c) 2018 Julian Triveri. All rights reserved.
//

#import "DCViewController.h"
#import "DCServerCommunicator.h"
#import "DCGuildListViewController.h"

@implementation DCViewController

- (void)viewDidLoad{
	[super viewDidLoad];
	self.navigationBar.barStyle = UIBarStyleBlack;
	self.navigationBar.barTintColor = [UIColor colorWithRed:32.0/255.0 green:34.0/255.0 blue:37.0/255.0 alpha:1.0];
	self.navigationBar.tintColor = [UIColor colorWithRed:88.0/255.0 green:101.0/255.0 blue:242.0/255.0 alpha:1.0];
	self.navigationBar.translucent = NO;
	self.navigationBar.titleTextAttributes = @{
		NSForegroundColorAttributeName: [UIColor colorWithWhite:0.97 alpha:1.0],
		NSFontAttributeName: [UIFont boldSystemFontOfSize:17.0]
	};
	[[UIApplication sharedApplication] setStatusBarStyle:UIStatusBarStyleLightContent animated:NO];
}


- (BOOL)shouldAutorotateToInterfaceOrientation:(UIInterfaceOrientation)interfaceOrientation{
	return (interfaceOrientation == UIInterfaceOrientationPortrait);
}

@end
