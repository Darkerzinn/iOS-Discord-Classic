//
//  DCSettingsViewController.m
//  Discord Classic
//
//  Created by Trevir on 3/18/18.
//  Copyright (c) 2018 Julian Triveri. All rights reserved.
//

#import "DCSettingsViewController.h"
#import "DCServerCommunicator.h"
#import "DCTools.h"

@implementation DCSettingsViewController

- (void)viewDidLoad{
	[super viewDidLoad];

	UIColor *background = [UIColor colorWithRed:32.0/255.0 green:34.0/255.0 blue:37.0/255.0 alpha:1.0];
	UIColor *panel = [UIColor colorWithRed:43.0/255.0 green:45.0/255.0 blue:49.0/255.0 alpha:1.0];
	self.tableView.backgroundColor = background;
	self.tableView.separatorColor = [UIColor colorWithWhite:0.22 alpha:1.0];

	self.tokenInputField.secureTextEntry = YES;
	self.tokenInputField.textColor = [UIColor colorWithWhite:0.96 alpha:1.0];
	self.tokenInputField.tintColor = [UIColor colorWithRed:88.0/255.0 green:101.0/255.0 blue:242.0/255.0 alpha:1.0];
	self.tokenInputField.backgroundColor = panel;
	self.tokenInputField.keyboardAppearance = UIKeyboardAppearanceDark;
	self.tokenInputField.autocapitalizationType = UITextAutocapitalizationTypeNone;
	self.tokenInputField.autocorrectionType = UITextAutocorrectionTypeNo;
	self.tokenInputField.spellCheckingType = UITextSpellCheckingTypeNo;

	NSString *token = DCServerCommunicator.sharedInstance.token;
	if (token.length > 0)
		self.tokenInputField.text = token;
}

- (void)viewWillDisappear:(BOOL)animated{
	[super viewWillDisappear:animated];

	NSString *updatedToken = self.tokenInputField.text ?: @"";
	if (![DCServerCommunicator saveUserToken:updatedToken]) {
		UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Falha ao salvar"
			message:@"Não foi possível salvar o token no Chaveiro deste dispositivo."
			delegate:nil cancelButtonTitle:@"OK" otherButtonTitles:nil];
		[alert show];
		return;
	}

	[NSUserDefaults.standardUserDefaults removeObjectForKey:@"token"];
	NSString *oldToken = DCServerCommunicator.sharedInstance.token ?: @"";
	if (![oldToken isEqualToString:updatedToken]) {
		DCServerCommunicator.sharedInstance.token = updatedToken.length > 0 ? updatedToken : nil;
		[DCServerCommunicator.sharedInstance reconnect];
	}
}

- (void)tableView:(UITableView *)tableView willDisplayCell:(UITableViewCell *)cell forRowAtIndexPath:(NSIndexPath *)indexPath{
	UIColor *panel = [UIColor colorWithRed:43.0/255.0 green:45.0/255.0 blue:49.0/255.0 alpha:1.0];
	UIColor *primaryText = [UIColor colorWithWhite:0.92 alpha:1.0];
	UIColor *mutedText = [UIColor colorWithWhite:0.68 alpha:1.0];
	cell.backgroundColor = panel;
	cell.contentView.backgroundColor = panel;
	cell.textLabel.textColor = primaryText;
	cell.detailTextLabel.textColor = mutedText;
	cell.tintColor = [UIColor colorWithRed:88.0/255.0 green:101.0/255.0 blue:242.0/255.0 alpha:1.0];
	for (UIView *subview in cell.contentView.subviews) {
		if ([subview isKindOfClass:UILabel.class])
			((UILabel *)subview).textColor = primaryText;
	}
}

- (void)tableView:(UITableView *)tableView willDisplayHeaderView:(UIView *)view forSection:(NSInteger)section{
	if ([view isKindOfClass:UITableViewHeaderFooterView.class]) {
		UITableViewHeaderFooterView *header = (UITableViewHeaderFooterView *)view;
		header.textLabel.textColor = [UIColor colorWithWhite:0.70 alpha:1.0];
	}
}

- (void)tableView:(UITableView *)tableView willDisplayFooterView:(UIView *)view forSection:(NSInteger)section{
	if ([view isKindOfClass:UITableViewHeaderFooterView.class]) {
		UITableViewHeaderFooterView *footer = (UITableViewHeaderFooterView *)view;
		footer.textLabel.textColor = [UIColor colorWithWhite:0.62 alpha:1.0];
	}
}

- (IBAction)openTutorial:(id)sender {
	UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Proteja seu token"
		message:@"Este cliente é experimental e não é oficial. O token é uma credencial: não o envie por e-mail ou SMS nem o compartilhe. Quando salvo, fica no Chaveiro deste dispositivo."
		delegate:nil cancelButtonTitle:@"Entendi" otherButtonTitles:nil];
	[alert show];
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath{
	if(indexPath.row == 1 && indexPath.section == 1){
		[DCTools joinGuild:@"A93uJh3"];
		[self performSegueWithIdentifier:@"Settings to Test Channel" sender:self];
	}
}

- (void)prepareForSegue:(UIStoryboardSegue *)segue sender:(id)sender{
	if ([segue.identifier isEqualToString:@"Settings to Test Channel"]){
		DCChatViewController *chatViewController = [segue destinationViewController];

		if ([chatViewController isKindOfClass:DCChatViewController.class]){
			DCServerCommunicator.sharedInstance.selectedChannel = [DCServerCommunicator.sharedInstance.channels objectForKey:@"422135452657647622"];
			chatViewController.messages = NSMutableArray.new;
			[chatViewController.navigationItem setTitle:@"Canal de teste #geral"];
			[chatViewController getMessages:50 beforeMessage:nil];
			[chatViewController setViewingPresentTime:YES];
		}
	}
}

@end
