//
//  DCGuildViewController.m
//  Discord Classic
//
//  Created by Julian Triveri on 3/4/18.
//  Copyright (c) 2018 Julian Triveri. All rights reserved.
//

#import "DCGuildListViewController.h"
#import "DCChannelListViewController.h"
#import "DCServerCommunicator.h"
#import "DCGuild.h"
#import "DCTools.h"

@implementation DCGuildListViewController

- (void)viewDidLoad{
	[super viewDidLoad];
	self.view.backgroundColor = [UIColor colorWithRed:32.0/255.0 green:34.0/255.0 blue:37.0/255.0 alpha:1.0];
	self.tableView.backgroundColor = self.view.backgroundColor;
	self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
	self.tableView.indicatorStyle = UIScrollViewIndicatorStyleWhite;
	self.tableView.rowHeight = 58.0;
	
	//Go to settings if no token is set
	if(!DCServerCommunicator.sharedInstance.token.length)
		[self performSegueWithIdentifier:@"to Settings" sender:self];
	
	[NSNotificationCenter.defaultCenter addObserver:self selector:@selector(handleReady) name:@"READY" object:nil];
	
	[NSNotificationCenter.defaultCenter addObserver:self selector:@selector(handleReady) name:@"MESSAGE ACK" object:nil];
	
	[NSNotificationCenter.defaultCenter addObserver:self selector:@selector(handleReady) name:@"RELOAD GUILD LIST" object:nil];
}


- (void)handleReady {
	//Refresh tableView data on READY notification
	    dispatch_async(dispatch_get_main_queue(), ^{
	        NSArray *guilds = DCServerCommunicator.sharedInstance.guilds;
	        if ([guilds isKindOfClass:NSArray.class]) {
	            NSArray *sortedGuilds = [guilds sortedArrayUsingComparator:^NSComparisonResult(DCGuild *firstGuild, DCGuild *secondGuild) {
	                BOOL firstIsDM = [firstGuild.name isEqualToString:@"Mensagens diretas"];
	                BOOL secondIsDM = [secondGuild.name isEqualToString:@"Mensagens diretas"];
	                if (firstIsDM != secondIsDM) return firstIsDM ? NSOrderedAscending : NSOrderedDescending;
	                return [(firstGuild.name ?: @"") localizedCaseInsensitiveCompare:(secondGuild.name ?: @"")];
	            }];
	            DCServerCommunicator.sharedInstance.guilds = [sortedGuilds mutableCopy];
	        }
	        [self.tableView reloadData];
        
        if(VERSION_MIN(@"6.0") && !self.refreshControl){
            self.refreshControl = UIRefreshControl.new;
	            self.refreshControl.attributedTitle = [[NSAttributedString alloc] initWithString:@"Reconectar"];
            
            [self.tableView addSubview:self.refreshControl];
            
            [self.refreshControl addTarget:self action:@selector(reconnect) forControlEvents:UIControlEventValueChanged];
        }
    });
}


- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath{
	UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"Guild Cell"];

		DCGuild* guildAtRowIndex = [DCServerCommunicator.sharedInstance.guilds objectAtIndex:indexPath.row];
    
	//Show blue indicator if guild has any unread messages
	if(guildAtRowIndex.unread)
		[cell setAccessoryType:UITableViewCellAccessoryDetailDisclosureButton];
	else
		[cell setAccessoryType:UITableViewCellAccessoryDisclosureIndicator];
	
		//Guild name and icon
		[cell.textLabel setText:guildAtRowIndex.name];
	cell.backgroundColor = [UIColor colorWithRed:32.0/255.0 green:34.0/255.0 blue:37.0/255.0 alpha:1.0];
	cell.contentView.backgroundColor = cell.backgroundColor;
	cell.textLabel.textColor = [UIColor colorWithWhite:0.94 alpha:1.0];
	cell.textLabel.font = [UIFont boldSystemFontOfSize:16.0];
	cell.tintColor = [UIColor colorWithRed:88.0/255.0 green:101.0/255.0 blue:242.0/255.0 alpha:1.0];
	UIView *selectionView = [[UIView alloc] initWithFrame:cell.bounds];
	selectionView.backgroundColor = [UIColor colorWithRed:48.0/255.0 green:51.0/255.0 blue:60.0/255.0 alpha:1.0];
	cell.selectedBackgroundView = selectionView;
		[cell.imageView setImage:guildAtRowIndex.icon];
    cell.imageView.contentMode = UIViewContentModeScaleAspectFill;
    cell.imageView.clipsToBounds = YES;
    
	return cell;
}

- (void)tableView:(UITableView *)tableView willDisplayCell:(UITableViewCell *)cell forRowAtIndexPath:(NSIndexPath *)indexPath{
    // make guild icons a fixed size
    cell.imageView.frame = CGRectMake(0, 0, 40, 40);
    cell.imageView.layer.cornerRadius = cell.imageView.frame.size.height / 2.0;
    cell.imageView.layer.masksToBounds = YES;
    [cell.imageView setNeedsDisplay];
    [cell layoutIfNeeded];
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath{
	
	if([DCServerCommunicator.sharedInstance.guilds objectAtIndex:indexPath.row] != DCServerCommunicator.sharedInstance.selectedGuild){
		//Clear the loaded users array for lazy memory management. This will be fleshed out more later
		DCServerCommunicator.sharedInstance.loadedUsers = NSMutableDictionary.new;
		//Assign the selected guild
		DCServerCommunicator.sharedInstance.selectedGuild = [DCServerCommunicator.sharedInstance.guilds objectAtIndex:indexPath.row];
	}
	
	//Transition to channel list 
	[self performSegueWithIdentifier:@"Guilds to Channels" sender:self];
}

- (void)prepareForSegue:(UIStoryboardSegue *)segue sender:(id)sender{
	if ([segue.identifier isEqualToString:@"Guilds to Channels"]){
		
		DCChannelListViewController *channelListViewController = [segue destinationViewController];
		
		if ([channelListViewController isKindOfClass:DCChannelListViewController.class]) {
			//Assign selected guild for the channel list we are transitioning to. 
			channelListViewController.selectedGuild = DCServerCommunicator.sharedInstance.selectedGuild;
            
            // sort DMs by most recent
            if ([channelListViewController.navigationItem.title isEqualToString:@"Mensagens diretas"]) {
                // Sort the DMs list by most recent...
                NSSortDescriptor *sortDescriptor = [NSSortDescriptor sortDescriptorWithKey:@"lastMessageId" ascending:NO selector:@selector(localizedStandardCompare:)];
                [channelListViewController.selectedGuild.channels sortUsingDescriptors:@[sortDescriptor]];
            }
        }
	}
}

- (IBAction)joinGuildPrompt:(id)sender{
	UIAlertView *joinPrompt = [[UIAlertView alloc] initWithTitle:@"Código de convite"
																 message:nil
																delegate:self
													 cancelButtonTitle:@"Cancelar"
													 otherButtonTitles:@"Entrar", nil];
	
	[joinPrompt setAlertViewStyle:UIAlertViewStylePlainTextInput];
	[joinPrompt setDelegate:self];
	[joinPrompt show];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex{
	if ([[alertView buttonTitleAtIndex:buttonIndex] isEqualToString:@"Entrar"])
		[DCTools joinGuild:[alertView textFieldAtIndex:0].text];
}

- (void)reconnect {
	[DCServerCommunicator.sharedInstance reconnect];
    if (VERSION_MIN(@"6.0"))
        [self.refreshControl endRefreshing];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView{return 1;}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section{return DCServerCommunicator.sharedInstance.guilds.count;}

@end
